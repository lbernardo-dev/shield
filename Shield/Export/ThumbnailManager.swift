import ImageIO
import UIKit

// MARK: - ThumbnailManager

/// Thumbnails live only in memory: they show the original without masks, so none is written to disk.
actor ThumbnailManager {
  static let shared = ThumbnailManager()

  private let memoryCache = NSCache<NSString, UIImage>()

  private init() {
    memoryCache.countLimit = 150
    memoryCache.totalCostLimit = 40 * 1024 * 1024
  }

  func thumbnail(
    for filename: String,
    isVaulted: Bool = false,
    maxPixelSize: CGFloat = 360
  ) async -> UIImage? {
    let cacheKey = "\(filename)_\(Int(maxPixelSize))_\(isVaulted)" as NSString
    if let cached = memoryCache.object(forKey: cacheKey) { return cached }

    let url = AppState.resolveImageURL(fileName: filename, isVaulted: isVaulted)
    guard let data = try? SecureFileStore.shared.read(from: url),
      let source = CGImageSourceCreateWithData(data as CFData, nil),
      let cgThumb = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceShouldCacheImmediately: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ] as CFDictionary)
    else { return nil }

    let thumbnail = UIImage(cgImage: cgThumb)
    memoryCache.setObject(thumbnail, forKey: cacheKey, cost: cgThumb.bytesPerRow * cgThumb.height)
    return thumbnail
  }

  func clearAll() {
    memoryCache.removeAllObjects()
  }

  /// Versions up to 1.1.9 kept readable thumbnails of the originals here.
  static let legacyDirectory = URL.documentsDirectory
    .appendingPathComponent("shield_thumbnails", isDirectory: true)

  func removeLegacyFiles() {
    try? FileManager.default.removeItem(at: Self.legacyDirectory)
  }
}
