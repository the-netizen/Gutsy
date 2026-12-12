import SwiftUI
import AuthenticationServices

/// Full-screen "Manage account". Guests see a sign-in prompt; signed-in users can edit their profile.
struct ManageAccountView: View {
    @Environment(AccountStore.self) private var account
    @Environment(\.dismiss) private var dismiss

    private static let maxNameLength = 40
    private static let privacyPolicyURL = "https://the-netizen.github.io/Gutsy-Privacy-Policy/"

    @State private var nameDraft = ""
    @State private var showChangePhoto = false
    @State private var showDeleteConfirm = false

    private var hasChanges: Bool {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed != account.displayName
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(spacing: 16) {
                    photoSection
                    profileSection
                    if account.isSignedIn {
                        syncAndAccountSection
                    } else {
                        guestContent
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.bg)
        .safeAreaInset(edge: .bottom) {
            if hasChanges { saveButton }
        }
        .sheet(isPresented: $showChangePhoto) {
            ChangePhotoSheet().presentationDetents([.large])
        }
        .confirmationDialog("Delete account?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete account", role: .destructive) {
                account.deleteAccount()
                dismiss()
            }
        } message: {
            Text("This signs you out and resets your profile. Your logged meals stay on this iPhone.")
        }
        .onAppear { nameDraft = account.displayName }
        .task { await account.refreshCredentialState() }
    }

    // MARK: - Pieces

    private var topBar: some View {
        ZStack {
            Text("Manage account").font(.title2)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.component).shadow(color: .black.opacity(0.1), radius: 6, y: 2))
                }
                .accessibilityLabel("Back")
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var photoSection: some View {
        VStack(spacing: 8) {
            Button { showChangePhoto = true } label: {
                AvatarView(avatar: account.avatar, size: 100)
                    .overlay(Circle().stroke(Color.gray.opacity(0.25), lineWidth: 4))
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "pencil")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(Color.accentColor))
                    }
            }
            Button("Change photo") { showChangePhoto = true }
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    // MARK: - Guest

    private var guestContent: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Save your progress").font(.title3.bold())
                Text("Sign in once and your plants, streak and badges follow you, even on a new phone.")
                    .foregroundStyle(.secondary)
                benefit("arrow.triangle.2.circlepath", "Keep your plant history across devices")
                benefit("flame", "Never lose your streak if you switch phones")
                benefit("iphone", "Restore everything after a reinstall")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color.accentColor.opacity(0.2)))

            SignInWithAppleButton(.continue) { request in
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                account.handleSignIn(result)
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 52)
            .clipShape(Capsule())
            .padding(.top, 8)

            Button("Maybe Later") { dismiss() }
                .font(.headline)
                .foregroundStyle(Color.accentColor)
                .padding(.vertical, 8)

            // Markdown link inside Text opens in Safari; tinted to match the app
            Text("By continuing you agree to our [Privacy Policy](\(Self.privacyPolicyURL)).")
                .font(.caption)
                .foregroundStyle(.secondary)
                .tint(Color.accentColor)
                .multilineTextAlignment(.center)
        }
    }

    private func benefit(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.component))
            Text(text)
        }
    }

    // MARK: - Profile (guests and signed-in users)

    private var profileSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Profile")
            card {
                HStack {
                    Text("Display name").foregroundStyle(.secondary)
                    TextField(AccountStore.defaultName, text: $nameDraft)
                        .multilineTextAlignment(.trailing)
                        .submitLabel(.done)
                        .onChange(of: nameDraft) { _, new in
                            if new.count > Self.maxNameLength { nameDraft = String(new.prefix(Self.maxNameLength)) }
                        }
                }
                .padding(16)
                if account.isSignedIn {
                    Divider().padding(.leading, 16)
                    HStack {
                        Text("Email").foregroundStyle(.secondary)
                        Spacer()
                        Text(account.email ?? "Hidden by Apple")
                            .foregroundStyle(.secondary)
                        Image(systemName: "lock").foregroundStyle(.secondary)
                    }
                    .padding(16)
                }
            }
            Text(account.isSignedIn
                 ? "Your email comes from your sign-in and cannot be edited here."
                 : "Guest, saved on this iPhone only.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Signed in

    private var syncAndAccountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Sign-in and Sync")
            card {
                HStack(spacing: 12) {
                    Image(systemName: "apple.logo").frame(width: 28)
                    Text("Signed in with Apple")
                    Spacer()
                }
                .padding(16)
                Divider().padding(.leading, 16)
                Toggle(isOn: Binding(get: { account.syncEnabled }, set: { account.setSyncEnabled($0) })) {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.triangle.2.circlepath").frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sync across devices")
                            if let last = account.lastSyncedAt {
                                Text("Last synced \(last.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .tint(Color.diversityGood)
                .padding(16)
            }

            card {
                Button { account.signOut() } label: {
                    Label("Log out", systemImage: "rectangle.portrait.and.arrow.right")
                        .frame(maxWidth: .infinity)
                        .padding(16)
                }
                Button("Delete account", role: .destructive) { showDeleteConfirm = true }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 16)
            }
            .foregroundStyle(Color.accentColor)
            .padding(.top, 20)

            Link("Privacy Policy", destination: URL(string: Self.privacyPolicyURL)!)
                .font(.footnote)
                .tint(Color.accentColor)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
        }
    }

    private var saveButton: some View {
        Button {
            account.setDisplayName(nameDraft)
            dismiss()
        } label: {
            Text("Save changes")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Capsule().fill(Color.accentColor.opacity(hasChanges ? 1 : 0.5)))
                .foregroundStyle(.white)
        }
        .disabled(!hasChanges)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.title3)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0, content: content)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.component))
    }
}

#Preview("Guest") {
    ManageAccountView().environment(AccountStore())
}
