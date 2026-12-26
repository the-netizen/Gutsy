import SwiftUI
import PhotosUI
import Observation
import UIKit

/// Where support lives. Change these in one place.
enum SupportInfo {
    static let email = "Gutsyapp@hotmail.com"
    static let privacyPolicyURL = URL(string: "https://the-netizen.github.io/Gutsy-Privacy-Policy/")!
    // from google sheet web app:
    static let feedbackEndpoint: URL? = URL(string: "https://script.google.com/macros/s/AKfycbyilFwSqz0sxKVZZ4rtGA1FZpFoQAM4fG-PboNGmQ5HSgBwDgojL7rtzbHZwwyf47Y1/exec")
    static let feedbackToken = "0aea2b7ba252486a7bad6a97ba01c5e9"

    /// A mail link with the subject filled in, for iPhones that can't use the in-app mail sheet
    static func mailtoURL(subject: String) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = email
        components.queryItems = [URLQueryItem(name: "subject", value: subject)]
        return components.url
    }

    static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    /// "Gutsy 1.1 (5), iOS 18.2, iPhone16,2"
    static var deviceSummary: String {
        var system = utsname()
        uname(&system)
        let model = withUnsafePointer(to: &system.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
        return "Gutsy \(appVersion), iOS \(UIDevice.current.systemVersion), \(model)"
    }
}

/// The three ways to reach us from the Contact us popup
enum SupportOption: Identifiable {
    case suggestion, help, bugReport

    var id: Self { self }
}

/// The two kinds of in-app form
enum FeedbackKind {
    case suggestion, bugReport

    var title: LocalizedStringKey {
        switch self {
        case .suggestion: "Suggestion"
        case .bugReport: "Bug report"
        }
    }

    var placeholder: LocalizedStringKey {
        switch self {
        case .suggestion: "Write your suggestion here and upload picture if needed."
        case .bugReport: "What happened, and what did you expect to happen?"
        }
    }

    var subject: String {
        switch self {
        case .suggestion: "Gutsy Suggestion"
        case .bugReport: "Gutsy Bug Report (\(SupportInfo.appVersion))"
        }
    }

    var offersDeviceInfo: Bool { self == .bugReport }
}

/// State and rules for a Suggestion or Bug report form
@MainActor
@Observable
final class FeedbackViewModel {
    static let maxMessageLength = 500
    static let maxScreenshotBytes = 10 * 1024 * 1024

    let kind: FeedbackKind
    var message = ""
    var includeDeviceInfo = true
    private(set) var screenshot: Data?        // always JPEG
    private(set) var screenshotPreview: UIImage?
    var screenshotError: String?
    private(set) var isSending = false

    init(kind: FeedbackKind) {
        self.kind = kind
    }

    var canSubmit: Bool {
        !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Message text, plus app and device details when the user allows it
    var mailBody: String {
        var body = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if kind.offersDeviceInfo && includeDeviceInfo {
            body += "\n\n---\n\(SupportInfo.deviceSummary)"
        }
        return body
    }

    /// Keeps the message within the limit while typing or pasting
    func limitMessage() {
        if message.count > Self.maxMessageLength {
            message = String(message.prefix(Self.maxMessageLength))
        }
    }

    func loadScreenshot(from item: PhotosPickerItem?) async {
        guard let item else { return }
        screenshotError = nil
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            screenshotError = "Couldn't load that picture. Try another one."
            return
        }
        guard data.count <= Self.maxScreenshotBytes else {
            screenshotError = "That picture is over 10 MB. Choose a smaller one."
            return
        }
        // Photos can be HEIC, and full-size screenshots are heavy. Shrink and convert to a modest JPEG once.
        let resized = Self.downscaled(image, maxSide: 1600)
        screenshot = resized.jpegData(compressionQuality: 0.8)
        screenshotPreview = resized
    }

    /// Sends the report to the feedback sheet (see `FeedbackService`)
    func submit() async throws {
        isSending = true
        defer { isSending = false }
        try await FeedbackService.send(
            kind: kind,
            message: message.trimmingCharacters(in: .whitespacesAndNewlines),
            device: kind.offersDeviceInfo && includeDeviceInfo ? SupportInfo.deviceSummary : nil,
            screenshot: screenshot
        )
    }

    private static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxSide else { return image }
        let scale = maxSide / longest
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func removeScreenshot() {
        screenshot = nil
        screenshotPreview = nil
        screenshotError = nil
    }
}
