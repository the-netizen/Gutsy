import SwiftUI

/// Single source of truth for the colour that represents a diversity percentage.
/// Used by the Overall Diversity ring and the profile plant-count arc.
enum DiversityStyle {
    static func color(for percentage: Double) -> Color {
        switch percentage {
        case 0..<5:   return Color(.systemGray)
        case 5..<15:  return Color("diversityPoor")
        case 15..<50: return Color("diversityCareful")
        case 50..<75: return Color("diversityAverage")
        default:      return Color("diversityGood")
        }
    }
}
