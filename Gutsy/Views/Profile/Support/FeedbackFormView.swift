import SwiftUI
import PhotosUI
import MessageUI

/// Suggestion and Bug report form: a message, an optional screenshot, and (bugs only) device info.
/// Submit sends the report to the feedback sheet (or, until that's set up, opens a pre-filled email).
struct FeedbackFormView: View {
    @State private var model: FeedbackViewModel
    @State private var screenshotItem: PhotosPickerItem?
    @State private var showMail = false
    @State private var showMailUnavailable = false
    @State private var showThanks = false
    @State private var showSendFailed = false
    @Environment(\.dismiss) private var dismiss

    init(kind: FeedbackKind) {
        _model = State(initialValue: FeedbackViewModel(kind: kind))
    }

    var body: some View {
        PreferenceScreen(title: model.kind.title) {
            messageSection
            screenshotSection
            if model.kind.offersDeviceInfo { deviceInfoToggle }
        }
        .safeAreaInset(edge: .bottom) { submitButton }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: screenshotItem) { _, item in
            Task { await model.loadScreenshot(from: item) }
        }
        .sheet(isPresented: $showMail) {
            MailComposer(subject: model.kind.subject, body: model.mailBody, attachment: model.screenshot) { result in
                showMail = false
                if result == .sent { dismiss() }
            }
            .ignoresSafeArea()
        }
        .alert("Thank you!", isPresented: $showThanks) {
            Button("OK") { dismiss() }
        } message: {
            Text(model.kind == .bugReport
                 ? "Your bug report was sent. We'll look into it."
                 : "Your suggestion was sent. We love hearing your ideas.")
        }
        .alert("Couldn't send", isPresented: $showSendFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check your connection and try again.")
        }
        .overlay {
            if model.isSending {
                ProgressView("Sending…")
                    .padding(24)
                    .background(RoundedRectangle(cornerRadius: 16).fill(.regularMaterial))
            }
        }
        .alert("Mail isn't set up", isPresented: $showMailUnavailable) {
            Button("Copy email address") { UIPasteboard.general.string = SupportInfo.email }
            Button("OK", role: .cancel) {}
        } message: {
            Text("Add an email account in the Mail app, or write to us at \(SupportInfo.email).")
        }
    }

    /// Posts to the feedback sheet. Until that's set up, falls back to an email.
    private func submit() async {
        guard FeedbackService.isConfigured else {
            if MailComposer.isAvailable { showMail = true } else { showMailUnavailable = true }
            return
        }
        do {
            try await model.submit()
            showThanks = true
        } catch {
            showSendFailed = true
        }
    }

    // MARK: - Pieces

    private var messageSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("Message").font(.title3)
                Text("Required")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.accentColor.opacity(0.15)))
            }
            ZStack(alignment: .topLeading) {
                TextEditor(text: $model.message)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 160)
                    .onChange(of: model.message) { _, _ in model.limitMessage() }
                if model.message.isEmpty {
                    Text(model.kind.placeholder)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                        .allowsHitTesting(false)
                }
            }
            .padding(12)
            .overlay(alignment: .bottomTrailing) {
                Text("\(model.message.count) / \(FeedbackViewModel.maxMessageLength)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(12)
            }
            .preferenceCard()
        }
    }

    private var screenshotSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("Screenshot").font(.title3)
                Text("Optional").font(.footnote).foregroundStyle(.secondary)
            }
            PhotosPicker(selection: $screenshotItem, matching: .images) {
                if let preview = model.screenshotPreview {
                    attachedScreenshot(preview)
                } else {
                    addScreenshotPrompt
                }
            }
            .buttonStyle(.plain)
            if let error = model.screenshotError {
                Text(error).font(.footnote).foregroundStyle(.red)
            }
        }
    }

    private var addScreenshotPrompt: some View {
        VStack(spacing: 8) {
            Image(systemName: "square.and.arrow.up")
                .foregroundStyle(Color.accentColor)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            Text("Add a screenshot").font(.subheadline.weight(.semibold))
            Text("PNG or JPG, up to 10 MB")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.accentColor.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        )
    }

    private func attachedScreenshot(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity, maxHeight: 220)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(alignment: .topTrailing) {
                Button {
                    screenshotItem = nil
                    model.removeScreenshot()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .black.opacity(0.6))
                        .padding(8)
                }
                .accessibilityLabel("Remove screenshot")
            }
    }

    private var deviceInfoToggle: some View {
        Toggle(isOn: $model.includeDeviceInfo) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Include app and device info")
                Text(SupportInfo.deviceSummary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .tint(Color.diversityGood)
        .padding(16)
        .preferenceCard()
    }

    private var submitButton: some View {
        Button {
            Task { await submit() }
        } label: {
            HStack(spacing: 8) {
                Text("Submit")
                Image(systemName: "arrow.right")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().fill(model.canSubmit ? Color.accentColor : Color.gray.opacity(0.25)))
            .foregroundStyle(model.canSubmit ? Color.white : Color.secondary)
        }
        .disabled(!model.canSubmit || model.isSending)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
}

#Preview("Suggestion") {
    FeedbackFormView(kind: .suggestion)
}

#Preview("Bug report") {
    FeedbackFormView(kind: .bugReport)
}
