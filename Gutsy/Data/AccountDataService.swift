import Foundation
import SwiftData
import CloudKit

/// Bulk deletion of the user's meal data, on this device and in their iCloud.
enum AccountDataService {
    static let containerID = "iCloud.com.lala.Gutsy"

    /// SwiftData mirrors through Core Data, which keeps everything in this one custom zone
    private static let zoneID = CKRecordZone.ID(zoneName: "com.apple.coredata.cloudkit.zone",
                                                ownerName: CKCurrentUserDefaultName)

    /// Deletes every meal, tag and photo on this device. While sync is on, SwiftData also
    /// sends these deletions to iCloud.
    @MainActor
    static func deleteAllLocalData(in context: ModelContext) throws {
        for meal in try context.fetch(FetchDescriptor<MealLog>()) {
            if let filename = meal.imagePath { ImageStorage.delete(filename: filename) }  // legacy photo file
            context.delete(meal)
        }
        for tag in try context.fetch(FetchDescriptor<Tag>()) {
            context.delete(tag)
        }
        try context.save()
        MealImageCache.shared.removeAllObjects()
    }

    /// Deletes the whole iCloud copy straight from Apple's servers. This doesn't rely on the
    /// queued per-record deletions finishing, so the data is gone even if the app closes right after.
    static func deleteCloudData() async throws {
        do {
            try await CKContainer(identifier: containerID).privateCloudDatabase.deleteRecordZone(withID: zoneID)
        } catch let error as CKError where error.code == .zoneNotFound {
            // Nothing was ever uploaded, so there is nothing to delete
        } catch let error as CKError where error.code == .notAuthenticated {
            // Not signed in to iCloud on this device, so Gutsy can't have synced from here
        }
    }
}
