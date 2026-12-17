import SwiftUI
import SwiftData

@Model
class Tag {
    // CloudKit needs a default for every property and optional relationships
    var name: String = ""
    var colorName: String = ""
    var meals: [MealLog]? = []   // inverse is declared on MealLog.tagStorage

    init(name: String, colorName: String) {
        self.name = name
        self.colorName = colorName
    }

    var color: Color { Color(colorName) }
}

extension Tag {
    static let palette: [String] = [
        "color_fruits", "color_vegetables", "color_wholegrains",
        "color_legumes", "color_nuts", "color_herbs"
    ]
    static let maxNameLength = 12   // capped
}
