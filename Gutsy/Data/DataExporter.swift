import Foundation
import UIKit

/// Builds the "Export my data" file: a zip with the meal history as CSV (for spreadsheets) and
/// JSON (complete copy), plus every meal photo. The user's email and Apple ID are not included.
enum DataExporter {
    /// Plain copy of one meal, so the file work can run off the main thread
    struct MealSnapshot: Sendable {
        let id: UUID
        let date: Date
        let plants: [PlantRecord]
        let tags: [String]
        let insight: String?
        let photo: Data?
    }

    struct PlantRecord: Codable, Sendable {
        let name: String
        let group: String
        let benefit: String
    }

    struct Profile: Sendable {
        let displayName: String
        let weeklyGoal: Int
    }

    private struct ExportFile: Codable {
        struct Meal: Codable {
            let id: String
            let date: Date
            let plants: [PlantRecord]
            let tags: [String]
            let insight: String?
            let photo: String?
        }
        let exportedAt: Date
        let app: String
        let displayName: String
        let weeklyGoal: Int
        let totalMeals: Int
        let uniquePlantsEver: Int
        let meals: [Meal]
    }

    enum ExportError: Error { case zipFailed }

    @MainActor
    static func snapshot(of meals: [MealLog]) -> [MealSnapshot] {
        meals.map { meal in
            MealSnapshot(
                id: meal.id,
                date: meal.date,
                plants: meal.confirmedPlants.map { PlantRecord(name: $0.name, group: $0.group, benefit: $0.benefit) },
                tags: meal.tags.map(\.name),
                insight: meal.mealInsight,
                // Photos that haven't been migrated yet still live in a file
                photo: meal.imageData ?? meal.imagePath.flatMap(ImageStorage.load(from:))?.jpegData(compressionQuality: 0.85)
            )
        }
    }

    /// Writes the files and returns the zip's location (in the temporary folder)
    static func makeArchive(meals: [MealSnapshot], profile: Profile) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try build(meals: meals.sorted { $0.date < $1.date }, profile: profile)
        }.value
    }

    private static func build(meals: [MealSnapshot], profile: Profile) throws -> URL {
        let fm = FileManager.default
        let stamp = Date.now.formatted(.iso8601.year().month().day())
        let folderName = "Gutsy-data-\(stamp)"
        let folder = fm.temporaryDirectory.appendingPathComponent(folderName, isDirectory: true)
        let zip = fm.temporaryDirectory.appendingPathComponent("\(folderName).zip")
        try? fm.removeItem(at: folder)
        try? fm.removeItem(at: zip)
        try fm.createDirectory(at: folder.appendingPathComponent("photos"), withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }

        // Photos
        var photoNames: [UUID: String] = [:]
        for meal in meals {
            guard let data = meal.photo else { continue }
            let name = "photos/\(meal.id.uuidString).jpg"
            try data.write(to: folder.appendingPathComponent(name))
            photoNames[meal.id] = name
        }

        // JSON: the complete copy
        let file = ExportFile(
            exportedAt: .now,
            app: "Gutsy \(SupportInfo.appVersion)",
            displayName: profile.displayName,
            weeklyGoal: profile.weeklyGoal,
            totalMeals: meals.count,
            uniquePlantsEver: Set(meals.flatMap { $0.plants.map { $0.name.lowercased() } }).count,
            meals: meals.map {
                ExportFile.Meal(id: $0.id.uuidString, date: $0.date, plants: $0.plants, tags: $0.tags,
                                insight: $0.insight, photo: photoNames[$0.id])
            }
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(file).write(to: folder.appendingPathComponent("gutsy-data.json"))

        // CSV: one row per meal, and one row per plant in a meal
        let isoDate = Date.ISO8601FormatStyle()
        var mealRows = [csvRow(["date", "meal_id", "plant_count", "plants", "tags", "insight", "photo"])]
        var plantRows = [csvRow(["date", "meal_id", "plant", "group"])]
        for meal in meals {
            let date = meal.date.formatted(isoDate)
            mealRows.append(csvRow([
                date, meal.id.uuidString, String(meal.plants.count),
                meal.plants.map(\.name).joined(separator: "; "),
                meal.tags.joined(separator: "; "),
                meal.insight ?? "", photoNames[meal.id] ?? ""
            ]))
            for plant in meal.plants {
                plantRows.append(csvRow([date, meal.id.uuidString, plant.name, plant.group]))
            }
        }
        try mealRows.joined(separator: "\n").write(to: folder.appendingPathComponent("meals.csv"), atomically: true, encoding: .utf8)
        try plantRows.joined(separator: "\n").write(to: folder.appendingPathComponent("plants.csv"), atomically: true, encoding: .utf8)

        return try zipFolder(folder, to: zip)
    }

    /// Asking the file system for a folder "for uploading" gives back a zip of it
    private static func zipFolder(_ folder: URL, to destination: URL) throws -> URL {
        var coordinationError: NSError?
        var copyError: Error?
        var result: URL?
        NSFileCoordinator().coordinate(readingItemAt: folder, options: .forUploading, error: &coordinationError) { zipped in
            do {
                try FileManager.default.copyItem(at: zipped, to: destination)
                result = destination
            } catch {
                copyError = error
            }
        }
        if let error = coordinationError ?? copyError { throw error }
        guard let result else { throw ExportError.zipFailed }
        return result
    }

    private static func csvRow(_ fields: [String]) -> String {
        fields.map { field in
            guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" }) else { return field }
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        .joined(separator: ",")
    }
}
