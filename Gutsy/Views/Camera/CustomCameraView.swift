import SwiftUI

// Full custom camera capture screen 
struct CustomCameraView: View {
    let onCapture: (UIImage) -> Void
    let onCancel: () -> Void
    let onRequestGallery: () -> Void
    var onRequestVoice: () -> Void = {}
    var onRequestBarcode: () -> Void = {}
    var onRequestSearch: () -> Void = {}

    @StateObject private var camera = AVCameraController()

    // Height of the white panel from the bottom of the screen upward
//    private let bottomPanelHeight: CGFloat = 180

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch camera.permissionState {
            case .authorized:
                CameraLoading(session: camera.session)
                    .ignoresSafeArea()
                    .overlay {
                        CameraGuideOverlay()
                            .padding(.horizontal, 24)
                            .padding(.top, 100)
                            .padding(.bottom, 300)
                    }
            case .denied:
                permissionDeniedMessage
            case .notDetermined:
                ProgressView().tint(.white)
            }
            
            VStack(spacing: 0){
                topRow
                Spacer()
//                methodRow
                bottomRow
            }
//            .padding(.horizontal, 20)
//            .padding(.top, 12)
//            .padding(.bottom, 24)
            
        }
        .onAppear { camera.checkPermissionAndStart() }
        .onDisappear { camera.stopSession() }
    }

    private var topRow: some View {
        HStack {
            IconButton(systemImage: "chevron.left", action: onCancel)
                .padding(.horizontal, 20)
            Spacer()
        }
    }

//    private var methodRow: some View {
//        HStack(spacing: 12) {
//            InputMealButton(systemImage: "mic.fill", label: "Voice", action: onRequestVoice)
//            InputMealButton(systemImage: "barcode.viewfinder", label: "Barcode", action: onRequestBarcode)
//            InputMealButton(systemImage: "magnifyingglass", label: "Search", action: onRequestSearch)
//        }
//        .padding(.horizontal, 20)
//        .padding(.top, 20)
//        .background(.black)
//    }

    private var bottomRow: some View {
        HStack {
            IconButton(systemImage: "photo.on.rectangle", action: onRequestGallery)
            Spacer()
            shutterButton
            Spacer()
            IconButton(systemImage: "arrow.triangle.2.circlepath.camera") {
                camera.flipCamera()
            }
        }
        .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .padding(.top, 40)
            .background(.black)
    }

    private var shutterButton: some View {
        Button {
            camera.capturePhoto { image in
                onCapture(image)
            }
        } label: {
            Circle()
                .fill(Color.accentColor)
                .frame(width: 70, height: 70)
        }
    }

    private var permissionDeniedMessage: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.fill")
                .font(.largeTitle)
                .foregroundColor(.white.opacity(0.6))
            Text("Camera access is off")
                .font(.headline)
                .foregroundColor(.white)
            Text("Enable it in Settings to take a meal photo.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .padding(.top, 8)
        }
        .padding(32)
    }
}

#Preview {
    CustomCameraView(onCapture: { _ in }, onCancel: {}, onRequestGallery: {})
}
