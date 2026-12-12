import SwiftUI

// "+N" tag with a random bacteria image from the groups of the new plants
struct NewBacteriaTag: View {
    let newPlants: [Plants]
    @State private var imageName: String?

    var body: some View {
        if !newPlants.isEmpty {
            HStack(spacing: 3) {
                if let imageName {
                    Image(imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                }
                Text("+\(newPlants.count)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color(.accent).opacity(0.5))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white, lineWidth: 2)) // white border
            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
            // Pick once per appearance so the image doesn't flicker on re-render
            .onAppear {
                if imageName == nil {
                    imageName = newPlants.compactMap { $0.groupEnum }.randomElement()?.bacteriaImage
                }
            }
        }
    }
}

#Preview {
    VStack(spacing: 8) {
        NewBacteriaTag(newPlants: [
            Plants(name: "Apple", group: SuperSixGroups.fruits.rawValue, benefit: ""),
            Plants(name: "Spinach", group: SuperSixGroups.vegetables.rawValue, benefit: "")
        ])
    }
    .padding()
    .background(Color(.systemGray6))
}
