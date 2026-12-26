import Foundation

/// Sends suggestions and bug reports to the Google Sheet behind `SupportInfo.feedbackEndpoint`,
/// so they stay separate from the support inbox. See `Tools/feedback-apps-script.gs`.
enum FeedbackService {
    enum SendError: Error {
        case notConfigured
        case rejected
    }

    static var isConfigured: Bool { SupportInfo.feedbackEndpoint != nil }

    private struct Payload: Encodable {
        let token: String
        let kind: String
        let message: String
        let device: String?
        let appVersion: String
        let screenshot: String?   // base64 JPEG
    }

    static func send(kind: FeedbackKind, message: String, device: String?, screenshot: Data?) async throws {
        guard let endpoint = SupportInfo.feedbackEndpoint else { throw SendError.notConfigured }

        let payload = Payload(
            token: SupportInfo.feedbackToken.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: kind == .bugReport ? "bug" : "suggestion",
            message: message,
            device: device,
            appVersion: SupportInfo.appVersion,
            screenshot: screenshot?.base64EncodedString()
        )

        var request = URLRequest(url: endpoint, timeoutInterval: 60)
        request.httpMethod = "POST"
        // Plain text keeps Google's endpoint happy; the script parses the JSON itself
        request.setValue("text/plain;charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              reply["ok"] as? Bool == true else {
            throw SendError.rejected
        }
    }
}
