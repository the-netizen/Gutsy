import SwiftUI
import Observation
import AuthenticationServices
import CloudKit
import CoreData

/// Owns the user's account: profile (name, picture), Sign in with Apple state and sync preference.
/// Everyone starts as a guest; signing in only adds an Apple identity on top of the local profile.
@MainActor
@Observable
final class AccountStore {
    static let defaultName = "A health enthusiast"

    private(set) var displayName: String
    private(set) var avatar: ProfileAvatar
    private(set) var email: String?
    private(set) var syncEnabled: Bool
    private(set) var lastSyncedAt: Date?
    private(set) var appleUserID: String?

    private(set) var iCloudStatus: CKAccountStatus = .couldNotDetermine
    private(set) var syncError: String?
    /// Shown as an alert by the sign-in screen; nil when there is nothing to report
    var authError: String?

    /// Whether this launch's database is mirrored to iCloud. The model container can't change while
    /// the app is running, so turning sync on or off only takes effect on the next launch.
    let syncActiveThisLaunch: Bool

    var isSignedIn: Bool { appleUserID != nil }
    var shouldSync: Bool { isSignedIn && syncEnabled }
    var needsRestart: Bool { shouldSync != syncActiveThisLaunch }

    /// Why iCloud can't be used right now, or nil when it's fine
    var iCloudMessage: String? {
        switch iCloudStatus {
        case .noAccount: "Sign in to iCloud in Settings to sync your meals."
        case .restricted: "iCloud is restricted on this iPhone, so Gutsy can't sync."
        case .temporarilyUnavailable: "iCloud is temporarily unavailable. Gutsy will retry."
        default: nil
        }
    }

    private let defaults: UserDefaults
    private static let storageKey = "account.profile"
    private static let keychainKey = "appleUserID"
    private static let dataOwnerKey = "dataOwnerID"
    private static func emailKey(for userID: String) -> String { "appleEmail.\(userID)" }

    /// Everything except the Apple user id, which lives in the Keychain
    private struct Stored: Codable {
        var displayName: String
        var avatar: ProfileAvatar
        var email: String?
        var syncEnabled: Bool
        var lastSyncedAt: Date?
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.data(forKey: Self.storageKey)
            .flatMap { try? JSONDecoder().decode(Stored.self, from: $0) }
        let userID = Keychain.get(Self.keychainKey)
        let syncOn = stored?.syncEnabled ?? true
        displayName = stored?.displayName ?? Self.defaultName
        avatar = stored?.avatar ?? .default
        email = stored?.email
        syncEnabled = syncOn
        lastSyncedAt = stored?.lastSyncedAt
        appleUserID = userID
        syncActiveThisLaunch = userID != nil && syncOn
    }

    // MARK: - Profile

    func setDisplayName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        displayName = trimmed.isEmpty ? Self.defaultName : trimmed
        save()
    }

    func setBuddy(_ group: SuperSixGroups) {
        replaceAvatar(with: .buddy(group))
    }

    /// Crops to a centred square, scales to 512px and stores it as the profile picture
    func setPhoto(_ image: UIImage) {
        guard let filename = ImageStorage.save(Self.squareAvatar(from: image)) else { return }
        replaceAvatar(with: .photo(filename))
    }

    func setSyncEnabled(_ enabled: Bool) {
        syncEnabled = enabled
        save()
    }

    private func replaceAvatar(with new: ProfileAvatar) {
        if case .photo(let old) = avatar, avatar != new { ImageStorage.delete(filename: old) }
        avatar = new
        save()
    }

    private static func squareAvatar(from image: UIImage, side: CGFloat = 512) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let shortest = min(image.size.width, image.size.height)
        let scale = side / shortest
        let drawSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let origin = CGPoint(x: (side - drawSize.width) / 2, y: (side - drawSize.height) / 2)
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(origin: origin, size: drawSize))
        }
    }

    // MARK: - Sign in with Apple

    /// `resetLocalData` clears this phone's meals. It only runs when a different Apple ID signs in
    /// than the one the meals belong to, so one person's meals never end up in someone else's iCloud.
    func handleSignIn(_ result: Result<ASAuthorization, Error>, resetLocalData: () throws -> Void) {
        let auth: ASAuthorization
        switch result {
        case .failure(let error):
            // Cancelling the Apple sheet is a choice, not a failure
            if (error as? ASAuthorizationError)?.code != .canceled {
                authError = "Couldn't sign in with Apple. Check your connection and try again."
            }
            return
        case .success(let value):
            auth = value
        }
        guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else { return }

        if let owner = Keychain.get(Self.dataOwnerKey), owner != credential.user {
            // Logged out earlier this launch, so the database is still syncing to the previous
            // person's iCloud. Deleting now would delete their data there too.
            guard !syncActiveThisLaunch else {
                authError = "Close and reopen Gutsy before signing in with a different Apple ID."
                return
            }
            do {
                try resetLocalData()
            } catch {
                authError = "Couldn't prepare Gutsy for a different account. Please try again."
                return
            }
        }

        appleUserID = credential.user
        Keychain.set(credential.user, for: Self.keychainKey)
        Keychain.set(credential.user, for: Self.dataOwnerKey)

        // Apple only returns email and name on the very first sign-in, so keep the email in the
        // Keychain (per Apple user) and restore it on later sign-ins, e.g. after logging out
        if let email = credential.email {
            self.email = email
            Keychain.set(email, for: Self.emailKey(for: credential.user))
        } else {
            self.email = Keychain.get(Self.emailKey(for: credential.user))
        }
        if let name = credential.fullName.flatMap({ PersonNameComponentsFormatter().string(from: $0) }),
           !name.isEmpty, displayName == Self.defaultName {
            displayName = name
        }
        save()
    }

    /// Signs out if the user revoked Gutsy in their Apple ID settings. Call when the app launches.
    func refreshCredentialState() async {
        guard let id = appleUserID else { return }
        let state = try? await ASAuthorizationAppleIDProvider().credentialState(forUserID: id)
        if state == .revoked || state == .notFound { signOut() }
    }

    /// Logs out of this phone. Meals stay on the device and in iCloud, and signing back in
    /// with the same Apple ID picks sync up again.
    func signOut() {
        appleUserID = nil
        email = nil
        lastSyncedAt = nil
        syncError = nil
        Keychain.set(nil, for: Self.keychainKey)
        save()
    }

    /// Resets the profile and removes every Keychain item. The caller deletes the meals first,
    /// on this device and in iCloud, see `AccountDataService`.
    func deleteAccount() {
        if let id = appleUserID { Keychain.set(nil, for: Self.emailKey(for: id)) }
        Keychain.set(nil, for: Self.dataOwnerKey)
        if case .photo(let file) = avatar { ImageStorage.delete(filename: file) }
        signOut()
        displayName = Self.defaultName
        avatar = .default
        syncEnabled = true
        save()
    }

    // MARK: - System events

    /// Keeps the account in step with the system: revoked Apple access, iCloud account changes and
    /// sync results. Run once from the app's root `.task`.
    func observeSystemEvents() async {
        await refreshCredentialState()
        await refreshICloudStatus()
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.listenForRevocation() }
            group.addTask { await self.listenForICloudAccountChanges() }
            group.addTask { await self.listenForSyncEvents() }
        }
    }

    func refreshICloudStatus() async {
        let status = try? await CKContainer(identifier: AccountDataService.containerID).accountStatus()
        iCloudStatus = status ?? .couldNotDetermine
    }

    private func listenForRevocation() async {
        for await _ in NotificationCenter.default.notifications(named: ASAuthorizationAppleIDProvider.credentialRevokedNotification) {
            signOut()
        }
    }

    private func listenForICloudAccountChanges() async {
        for await _ in NotificationCenter.default.notifications(named: .CKAccountChanged) {
            await refreshICloudStatus()
        }
    }

    /// SwiftData syncs through NSPersistentCloudKitContainer, which posts a notification for every import and export
    private func listenForSyncEvents() async {
        for await note in NotificationCenter.default.notifications(named: NSPersistentCloudKitContainer.eventChangedNotification) {
            guard syncActiveThisLaunch,
                  let event = note.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey] as? NSPersistentCloudKitContainer.Event,
                  let finished = event.endDate, event.type != .setup else { continue }

            if event.succeeded {
                let previous = lastSyncedAt
                lastSyncedAt = finished
                syncError = nil
                // Events arrive in bursts, so don't write to disk for every one
                if previous.map({ finished.timeIntervalSince($0) > 30 }) ?? true { save() }
            } else if let error = event.error, let message = Self.message(for: error) {
                syncError = message
            }
        }
    }

    /// Plain-language reason for a failed sync, or nil for temporary problems like being offline
    private static func message(for error: Error) -> String? {
        guard let ckError = error as? CKError else { return "Sync paused. Gutsy will retry automatically." }
        switch ckError.code {
        case .quotaExceeded: return "Your iCloud storage is full, so new meals can't sync."
        case .notAuthenticated: return "Sign in to iCloud in Settings to sync your meals."
        case .networkUnavailable, .networkFailure: return nil
        default: return "Sync paused. Gutsy will retry automatically."
        }
    }

    private func save() {
        let stored = Stored(displayName: displayName, avatar: avatar, email: email,
                            syncEnabled: syncEnabled, lastSyncedAt: lastSyncedAt)
        defaults.set(try? JSONEncoder().encode(stored), forKey: Self.storageKey)
    }
}

// MARK: - Keychain

private enum Keychain {
    private static let service = "com.gutsy.account"

    private static func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: key]
    }

    static func get(_ key: String) -> String? {
        var q = query(key)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let data = out as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func set(_ value: String?, for key: String) {
        SecItemDelete(query(key) as CFDictionary)
        guard let value, let data = value.data(using: .utf8) else { return }
        var q = query(key)
        q[kSecValueData as String] = data
        SecItemAdd(q as CFDictionary, nil)
    }
}
