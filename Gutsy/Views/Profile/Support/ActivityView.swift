import SwiftUI

/// A file waiting to be shared
struct ExportedFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// The system share sheet (Save to Files, AirDrop, Mail, ...)
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
