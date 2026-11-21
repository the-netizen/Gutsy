import SwiftUI

// four-corner focus-frame guide
struct CameraGuideOverlay: View {
    var cornerLength: CGFloat = 28
    var lineWidth: CGFloat = 3
    var color: Color = .white.opacity(0.9)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            Path { path in
                // Top-left
                path.move(to: CGPoint(x: 0, y: cornerLength))
                path.addLine(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: cornerLength, y: 0))
                // Top-right
                path.move(to: CGPoint(x: w - cornerLength, y: 0))
                path.addLine(to: CGPoint(x: w, y: 0))
                path.addLine(to: CGPoint(x: w, y: cornerLength))
                // Bottom-left
                path.move(to: CGPoint(x: 0, y: h - cornerLength))
                path.addLine(to: CGPoint(x: 0, y: h))
                path.addLine(to: CGPoint(x: cornerLength, y: h))
                // Bottom-right
                path.move(to: CGPoint(x: w - cornerLength, y: h))
                path.addLine(to: CGPoint(x: w, y: h))
                path.addLine(to: CGPoint(x: w, y: h - cornerLength))
            }
            .stroke(color, lineWidth: lineWidth)
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    ZStack {
        Color.black
        CameraGuideOverlay()
            .padding(.horizontal, 24)
            .padding(.vertical, 80)
    }
}
