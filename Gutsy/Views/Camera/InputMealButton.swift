import SwiftUI

//Reusable pill-style meal-input method button
struct InputMealButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.title3)
                Text(label)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(.white))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

#Preview {
    HStack(spacing: 12) {
        InputMealButton(systemImage: "mic.fill", label: "Voice", action: {})
        InputMealButton(systemImage: "barcode.viewfinder", label: "Barcode", action: {})
        InputMealButton(systemImage: "magnifyingglass", label: "Search", action: {})
    }
    .padding()
    .background(.black)
}
