import SwiftUI
import MessageUI

/// The iPhone's in-app mail sheet, addressed to Gutsy support.
/// Check `MailComposer.isAvailable` first: it needs a mail account set up on the phone.
struct MailComposer: UIViewControllerRepresentable {
    let subject: String
    var body: String = ""
    var attachment: Data? = nil
    let onFinish: (MFMailComposeResult) -> Void

    static var isAvailable: Bool { MFMailComposeViewController.canSendMail() }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients([SupportInfo.email])
        composer.setSubject(subject)
        composer.setMessageBody(body, isHTML: false)
        if let attachment {
            composer.addAttachmentData(attachment, mimeType: "image/jpeg", fileName: "screenshot.jpg")
        }
        return composer
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let onFinish: (MFMailComposeResult) -> Void

        init(onFinish: @escaping (MFMailComposeResult) -> Void) {
            self.onFinish = onFinish
        }

        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult, error: Error?) {
            onFinish(result)
        }
    }
}
