import UIKit

struct ImageStorage {

    static func save(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            print("❌ Could not convert image to data")
            return nil
        }
        let filename = UUID().uuidString + ".jpg"
        let url = documentsURL().appendingPathComponent(filename)
        do {
            try data.write(to: url)
            print("✅ Image saved:", filename)
            return filename            // store ONLY the filename
        } catch {
            print("❌ Image save failed:", error)
            return nil
        }
    }

    /// Meal photos are shown at card size, so shrink the longest side to `maxDimension` pixels.
    /// Takes a ~3 MB camera photo down to roughly 200 KB, which also keeps iCloud sync small.
    static func downscaledJPEG(_ image: UIImage, maxDimension: CGFloat = 1200, quality: CGFloat = 0.7) -> Data? {
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let ratio = min(1, maxDimension / longest)   // never upscale
        let size = CGSize(width: (image.size.width * ratio).rounded(), height: (image.size.height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1   // size is already in pixels
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))   // drawing also bakes in the orientation
        }
        return resized.jpegData(compressionQuality: quality)
    }

    static func load(from filename: String) -> UIImage? {
        let url = documentsURL().appendingPathComponent(filename)
        let exists = FileManager.default.fileExists(atPath: url.path)
        print("🖼️ load:", filename, "| exists:", exists, "| dir:", url.deletingLastPathComponent().lastPathComponent)
        return UIImage(contentsOfFile: url.path)
    }
    
    // Always resolves to the CURRENT container's Documents dir
    private static func documentsURL() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    static func delete(filename: String) {
        let url = documentsURL().appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: url)
    }
}
