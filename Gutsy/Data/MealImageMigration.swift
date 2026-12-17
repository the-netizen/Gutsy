import Foundation
import SwiftData
import UIKit

/// One-time move of meal photos from loose files in Documents into `MealLog.imageData`,
/// so they can sync through CloudKit. Safe to run on every launch: it only touches meals
/// that still have a legacy `imagePath` and no `imageData`.
enum MealImageMigration {
    static func run(in context: ModelContext) {
        let descriptor = FetchDescriptor<MealLog>(predicate: #Predicate { $0.imagePath != nil && $0.imageData == nil })
        guard let legacyMeals = try? context.fetch(descriptor), !legacyMeals.isEmpty else { return }

        var moved: [String] = []
        for meal in legacyMeals {
            guard let filename = meal.imagePath,
                  let image = ImageStorage.load(from: filename),
                  let data = ImageStorage.downscaledJPEG(image) else { continue }
            meal.imageData = data
            meal.imagePath = nil
            moved.append(filename)
        }

        // Delete the old files only after the new data is safely saved
        do {
            try context.save()
            moved.forEach { ImageStorage.delete(filename: $0) }
            print("✅ Moved \(moved.count) meal photos into the database")
        } catch {
            print("❌ Photo migration failed, keeping old files:", error)
        }
    }
}
