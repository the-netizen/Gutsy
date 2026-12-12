import SwiftUI
import PhotosUI

/// "Choose a profile picture" sheet: take a photo, pick from the library, or choose a Gutsy buddy.
struct ChangePhotoSheet: View {
    @Environment(AccountStore.self) private var account
    @Environment(\.dismiss) private var dismiss

    @State private var selectedBuddy: SuperSixGroups?
    @State private var pendingPhoto: UIImage?
    @State private var libraryItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var cameraImage: UIImage?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 3)

    private var cameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    var body: some View {
        VStack(spacing: 16) {
            header

            sourceRows

            HStack {
                Text("Gutsy buddies").font(.headline)
                Spacer()
                Text("\(SuperSixGroups.fruits.rawValue) buddy (default)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 4)

            buddyGrid

            // name of the curerntly selected bacteria

            Spacer(minLength: 0)

            Button(action: usePicture) {
                Text("Use this picture")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Capsule().fill(Color.accentColor))
                    .foregroundStyle(.white)
            }
        }
        .padding(20)
        .background(Color.bg)
        .onAppear {
            if case .buddy(let group) = account.avatar { selectedBuddy = group }
        }
        .onChange(of: libraryItem) { _, item in
            Task {
                guard let data = try? await item?.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else { return }
                choose(photo: image)
            }
        }
        .onChange(of: cameraImage) { _, image in
            if let image { choose(photo: image) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(selectedImage: $cameraImage, isPresented: $showCamera)
                .ignoresSafeArea()
        }
    }

    private var header: some View {
        HStack {
            Color.clear.frame(width: 60, height: 1) // balances Cancel so the title stays centred
            Spacer()
            Text("Choose a profile picture").font(.headline)
            Spacer()
            Button("Cancel") { dismiss() }
                .foregroundStyle(Color.accentColor)
                .frame(width: 60, alignment: .trailing)
        }
    }

    private var sourceRows: some View {
        VStack(spacing: 0) {
            if cameraAvailable {
                Button { showCamera = true } label: { row("camera", "Take photo") }
                Divider().padding(.leading, 52)
            }
            PhotosPicker(selection: $libraryItem, matching: .images) {
                row("photo", "Choose from library")
            }
        }
        .buttonStyle(.plain)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.component))
    }

    private func row(_ icon: String, _ title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).frame(width: 24)
            Text(title)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .contentShape(Rectangle())
    }

    private var buddyGrid: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(SuperSixGroups.allCases, id: \.self) { group in
                buddyCell(group)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.component))
    }

    private func buddyCell(_ group: SuperSixGroups) -> some View {
        let isSelected = selectedBuddy == group && pendingPhoto == nil
        return Button {
            selectedBuddy = group
            pendingPhoto = nil
        } label: {
            Image(group.bacteriaImage)
                .resizable()
                .scaledToFit()
                .padding(18)
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(Circle().fill(isSelected ? Color.accentColor.opacity(0.2) : Color.componentInner))
                .overlay(Circle().stroke(Color.accentColor, lineWidth: isSelected ? 3 : 0))
//                .overlay(alignment: .bottomTrailing) {
//                    if isSelected {
//                        Image(systemName: "checkmark.circle.fill")
//                            .foregroundStyle(.white, Color.accentColor)
//                            .font(.title3)
//                    }
//                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(group.rawValue) buddy")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func choose(photo: UIImage) {
        pendingPhoto = photo
        selectedBuddy = nil
    }

    private func usePicture() {
        if let pendingPhoto {
            account.setPhoto(pendingPhoto)
        } else if let selectedBuddy {
            account.setBuddy(selectedBuddy)
        }
        dismiss()
    }
}

#Preview {
    ChangePhotoSheet()
        .environment(AccountStore())
}
