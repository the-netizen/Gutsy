import SwiftUI
import SwiftData
import AuthenticationServices

/// Full-screen "Manage account". Guests see a sign-in prompt; signed-in users can edit their profile.
struct ManageAccountView: View {
    @Environment(AccountStore.self) private var account
    @Environment(\.dismiss) private var dismiss

    private static let maxNameLength = 40
    private static let privacyPolicyURL = SupportInfo.privacyPolicyURL.absoluteString

    @State private var nameDraft = ""
    @State private var showChangePhoto = false
    @Environment(\.modelContext) private var modelContext
    @Environment(WeeklyGoalSettings.self) private var goalSettings

    @State private var showDeleteConfirm = false
    @State private var showLogoutConfirm = false
    @State private var isDeleting = false
    @State private var deleteFailed = false
    @State private var showDeleted = false
    @State private var isExporting = false
    @State private var exportedFile: ExportedFile?
    @State private var exportFailed = false
    @State private var nothingToExport = false

    private var hasChanges: Bool {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed != account.displayName
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(spacing: 16) {
                    if account.needsRestart { restartNotice }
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
        .disabled(isDeleting || isExporting)   // no Back, Log out or second Delete while the deletion runs
        .interactiveDismissDisabled(isDeleting)
        .safeAreaInset(edge: .bottom) {
            if hasChanges { saveButton }
        }
        .sheet(isPresented: $showChangePhoto) {
            ChangePhotoSheet().presentationDetents([.large])
        }
        .sheet(item: $exportedFile) { file in
            ActivityView(items: [file.url]).presentationDetents([.medium, .large])
        }
        .alert("Couldn't export your data", isPresented: $exportFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please try again.")
        }
        .alert("Nothing to export yet", isPresented: $nothingToExport) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Log a meal first, then you can export your data.")
        }
        .confirmationDialog("Log out?", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
            Button("Log out", role: .destructive) { account.signOut() }
        } message: {
            Text("You can sign back in with Apple any time. Your meals stay on this iPhone and in iCloud.")
        }
        .confirmationDialog("Delete account?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete account and all data", role: .destructive) {
                Task { await deleteEverything() }
            }
        } message: {
            Text("This permanently deletes your account, every logged meal and photo, from this iPhone and from iCloud. This can't be undone.")
        }
        .alert("Couldn't delete your data", isPresented: $deleteFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check your connection and try again. You're still signed in.")
        }
        .alert("Account deleted", isPresented: $showDeleted) {
            Button("OK") { dismiss() }
        } message: {
            Text("Your account and data were deleted. Close and reopen Gutsy to finish. To also remove Gutsy from your Apple Account, go to Settings, then your name, then Sign in with Apple.")
        }
        .alert("Sign in failed", isPresented: Binding(get: { account.authError != nil },
                                                      set: { if !$0 { account.authError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(account.authError ?? "")
        }
        .overlay {
            if isExporting {
                ProgressView("Preparing your data…")
                    .padding(24)
                    .background(RoundedRectangle(cornerRadius: 16).fill(.regularMaterial))
            }
            if isDeleting {
                ProgressView("Deleting your data…")
                    .padding(24)
                    .background(RoundedRectangle(cornerRadius: 16).fill(.regularMaterial))
            }
        }
        .onAppear { nameDraft = account.displayName }
        .task {
            await account.refreshCredentialState()
            await account.refreshICloudStatus()
        }
    }

    /// Meals and photos first, then the iCloud copy. If either step fails nothing is signed out,
    /// so the user can simply try again.
    private func deleteEverything() async {
        isDeleting = true
        defer { isDeleting = false }
        do {
            try AccountDataService.deleteAllLocalData(in: modelContext)
            try await AccountDataService.deleteCloudData()
            account.deleteAccount()
            showDeleted = true
        } catch {
            deleteFailed = true
        }
    }

    /// Meals, plants, tags and photos as a zip the user can save or share
    private func exportData() async {
        let meals = (try? modelContext.fetch(FetchDescriptor<MealLog>(sortBy: [SortDescriptor(\.date)]))) ?? []
        guard !meals.isEmpty else {
            nothingToExport = true
            return
        }
        isExporting = true
        defer { isExporting = false }
        do {
            let url = try await DataExporter.makeArchive(
                meals: DataExporter.snapshot(of: meals),
                profile: .init(displayName: account.displayName, weeklyGoal: goalSettings.goal)
            )
            exportedFile = ExportedFile(url: url)
        } catch {
            exportFailed = true
        }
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

    /// The database is chosen at launch, so sync changes only apply after the app is reopened
    private var restartNotice: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.clockwise").foregroundStyle(Color.accentColor)
            Text(account.shouldSync
                 ? "Close and reopen Gutsy to start syncing."
                 : "Close and reopen Gutsy to stop syncing.")
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.accentColor.opacity(0.2)))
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
                account.handleSignIn(result) {
                    try AccountDataService.deleteAllLocalData(in: modelContext)
                }
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 52)
            .clipShape(Capsule())
            .padding(.top, 8)

            Button("Maybe Later") { dismiss() }
                .font(.headline)
                .foregroundStyle(Color.accentColor)
                .padding(.vertical, 8)

            Text(privacyNotice)
                .font(.caption)
                .foregroundStyle(.secondary)
                .tint(Color.accentColor)
                .multilineTextAlignment(.center)
        }
    }

    /// "Privacy Policy" is a real link, opens in Safari. A URL interpolated into a Text's Markdown
    /// isn't turned into a link, so the link is attached to an AttributedString instead.
    private var privacyNotice: AttributedString {
        var text = AttributedString("By continuing you agree to our Privacy Policy.")
        if let range = text.range(of: "Privacy Policy"), let url = URL(string: Self.privacyPolicyURL) {
            text[range].link = url
        }
        return text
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
                Divider().padding(.leading, 16)
                Button { Task { await exportData() } } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "square.and.arrow.up").frame(width: 28)
                        Text("Export my data")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if let status = account.iCloudMessage ?? account.syncError {
                Label(status, systemImage: "exclamationmark.icloud")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            card {
                Button { showLogoutConfirm = true } label: {
                    Label("Log out", systemImage: "rectangle.portrait.and.arrow.right")
                        .frame(maxWidth: .infinity)
                        .padding(16)
                }
                Button("Delete account", role: .destructive) { showDeleteConfirm = true }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 16)
                    .disabled(isDeleting)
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
    ManageAccountView()
        .environment(AccountStore())
        .environment(WeeklyGoalSettings())
        .modelContainer(for: MealLog.self, inMemory: true)
}
