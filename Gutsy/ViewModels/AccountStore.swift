import SwiftUI
import Observation
import AuthenticationServices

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

    var isSignedIn: Bool { appleUserID != nil }

    private let defaults: UserDefaults
    private static let storageKey = "account.profile"
    private static let keychainKey = "appleUserID"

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
        displayName = stored?.displayName ?? Self.defaultName
        avatar = stored?.avatar ?? .default
        email = stored?.email
        syncEnabled = stored?.syncEnabled ?? true
        lastSyncedAt = stored?.lastSyncedAt
        appleUserID = Keychain.get(Self.keychainKey)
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

    func handleSignIn(_ result: Result<ASAuthorization, Error>) {
        guard case .success(let auth) = result,
              let credential = auth.credential as? ASAuthorizationAppleIDCredential else { return }

        appleUserID = credential.user
        Keychain.set(credential.user, for: Self.keychainKey)

        // Apple only returns email and name on the very first sign-in, so keep them when present
        if let email = credential.email { self.email = email }
        if let name = credential.fullName.flatMap({ PersonNameComponentsFormatter().string(from: $0) }),
           !name.isEmpty, displayName == Self.defaultName {
            displayName = name
        }
        save()
    }

    /// Signs out if the user revoked Gutsy in their Apple ID settings. Call when the profile appears.
    func refreshCredentialState() async {
        guard let id = appleUserID else { return }
        let state = try? await ASAuthorizationAppleIDProvider().credentialState(forUserID: id)
        if state == .revoked || state == .notFound { signOut() }
    }

    func signOut() {
        appleUserID = nil
        email = nil
        lastSyncedAt = nil
        Keychain.set(nil, for: Self.keychainKey)
        save()
    }

    /// Signs out and resets the profile. Logged meals are kept on this device.
    func deleteAccount() {
        if case .photo(let file) = avatar { ImageStorage.delete(filename: file) }
        signOut()
        displayName = Self.defaultName
        avatar = .default
        syncEnabled = true
        save()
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
