import SwiftUI

struct CapturedMeal: Identifiable { //to make sure image is captured
    let id = UUID()
    let image: UIImage
}

struct CameraButton: View {
    var size: CGFloat = 70
    let onFinish: (Set<SuperSixGroups>) -> Void

    @State private var showCamera = false
    @State private var showGalleryPicker = false
    @State private var pendingGalleryPresent = false // gallery icon tapped while camera is up — swap after camera dismisses
    @State private var capturedImage: UIImage? = nil
    @State private var mealToProcess: CapturedMeal? = nil


    var body: some View {
        ZStack {
            Button {
                showCamera = true
            } label: {
                ZStack {
                    Circle()
                        .foregroundColor(.accentColor)
                        .frame(width: size, height: size)
                        .shadow(color: .pink.opacity(0.4), radius: 8, y: 4)
                    Image(systemName: "plus")
                        // Scale the glyph with the circle so it stays proportional at any size.
                        .font(.system(size: size * 0.36, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
        }
        // full custom camera UI
        .fullScreenCover(isPresented: $showCamera, onDismiss: handleCameraDismiss) {
            CustomCameraView(
                onCapture: { image in
                    capturedImage = image
                    showCamera = false
                },
                onCancel: { showCamera = false },
                onRequestGallery: {
                    pendingGalleryPresent = true
                    showCamera = false // dismiss camera first; handleCameraDismiss opens the gallery once it's gone
                }
            )
        }
        // Gallery picker
        .fullScreenCover(isPresented: $showGalleryPicker, onDismiss: startFlowIfCaptured) {
            CameraPicker(selectedImage: $capturedImage, isPresented: $showGalleryPicker, sourceType: .photoLibrary)
                .ignoresSafeArea()
        }
        // only present if meal captured
        .fullScreenCover(item: $mealToProcess) { meal in
            MealCaptureFlow(image: meal.image) { newGroups in
                mealToProcess = nil
                onFinish(newGroups)
            }
        }
    }

    // Runs after the camera cover finishes dismissing
    private func handleCameraDismiss() {
        if pendingGalleryPresent {
            pendingGalleryPresent = false
            showGalleryPicker = true
            return
        }
        startFlowIfCaptured()
    }

    private func startFlowIfCaptured() {
        guard let image = capturedImage else {
            return
        } //nth happens when user cancels camera or gallery
       mealToProcess = CapturedMeal(image: image)
       capturedImage = nil //reset for next capture
    }
}
#Preview("Camera Button") {
    CameraButton(onFinish: { _ in })
        .background(Color.bg)
}
