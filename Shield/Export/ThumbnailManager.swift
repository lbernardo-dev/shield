import ImageIO
import UIKit

extension ImageAdjustmentStore {
  var cacheSignature: String {
    "\(brightness)|\(contrast)|\(saturation)|\(sharpness)|\(rotation)|\(flipHorizontal)|\(flipVertical)|\(cropLeft)|\(cropRight)|\(cropTop)|\(cropBottom)"
  }
}

// MARK: - ThumbnailManager

/// Thumbnails live only in memory: they show the original without masks, so none is written to disk.
actor ThumbnailManager {
  static let shared = ThumbnailManager()

  private let memoryCache = NSCache<NSString, UIImage>()
  private var vaultedKeys = Set<String>()

  private init() {
    memoryCache.countLimit = 150
    memoryCache.totalCostLimit = 40 * 1024 * 1024
  }

  func thumbnail(
    for filename: String,
    isVaulted: Bool = false,
    maxPixelSize: CGFloat = 360,
    adjustment: ImageAdjustmentStore? = nil
  ) async -> UIImage? {
    let adjustmentKey = adjustment?.cacheSignature ?? "none"
    let cacheKeyString = "\(filename)_\(Int(maxPixelSize))_\(isVaulted)_\(adjustmentKey)"
    let cacheKey = cacheKeyString as NSString
    if let cached = memoryCache.object(forKey: cacheKey) { return cached }

    let baseKeyString = "\(filename)_\(Int(maxPixelSize))_\(isVaulted)_none"
    let baseKey = baseKeyString as NSString
    let baseThumbnail: UIImage
    if let cachedBase = memoryCache.object(forKey: baseKey) {
      baseThumbnail = cachedBase
    } else {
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
      baseThumbnail = UIImage(cgImage: cgThumb)
      memoryCache.setObject(baseThumbnail, forKey: baseKey, cost: cgThumb.bytesPerRow * cgThumb.height)
      if isVaulted { vaultedKeys.insert(baseKeyString) }
    }

    guard let adjustment else { return baseThumbnail }
    let adjusted = ExportEngine.applyImageAdjustment(baseThumbnail, store: adjustment) ?? baseThumbnail
    let cost = adjusted.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
    memoryCache.setObject(adjusted, forKey: cacheKey, cost: cost)
    if isVaulted { vaultedKeys.insert(cacheKeyString) }
    return adjusted
  }

  func clearVaulted() {
    for key in vaultedKeys { memoryCache.removeObject(forKey: key as NSString) }
    vaultedKeys.removeAll()
  }

  func clearAll() {
    memoryCache.removeAllObjects()
    vaultedKeys.removeAll()
  }

  /// Versions up to 1.1.9 kept readable thumbnails of the originals here.
  static let legacyDirectory = URL.documentsDirectory
    .appendingPathComponent("shield_thumbnails", isDirectory: true)

  func removeLegacyFiles() {
    try? FileManager.default.removeItem(at: Self.legacyDirectory)
  }
}

// MARK: - ImagePreviewCache

/// In-memory cache of decoded/adjusted full-page images shared between the editor,
/// the precision loupe, and the export preview. Never writes to disk and purges
/// Vault entries immediately when locking or backgrounding.
actor ImagePreviewCache {
  static let shared = ImagePreviewCache()

  private let memoryCache = NSCache<NSString, UIImage>()
  private var vaultedKeys = Set<String>()
  private var memoryWarningObserver: NSObjectProtocol?

  private init() {
    memoryCache.countLimit = 12
    memoryCache.totalCostLimit = 64 * 1024 * 1024
    memoryWarningObserver = NotificationCenter.default.addObserver(
      forName: UIApplication.didReceiveMemoryWarningNotification,
      object: nil,
      queue: nil
    ) { _ in
      Task { await ImagePreviewCache.shared.clearAll() }
    }
  }

  deinit {
    if let memoryWarningObserver {
      NotificationCenter.default.removeObserver(memoryWarningObserver)
    }
  }

  func rawImage(for fileName: String, isVaulted: Bool) -> UIImage? {
    let keyString = "raw|\(isVaulted)|\(fileName)"
    let key = keyString as NSString
    if let cached = memoryCache.object(forKey: key) { return cached }
    guard let loaded = AppState.loadImage(fileName: fileName, isVaulted: isVaulted) else {
      return nil
    }
    let cost = loaded.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
    memoryCache.setObject(loaded, forKey: key, cost: cost)
    if isVaulted { vaultedKeys.insert(keyString) }
    return loaded
  }

  func image(
    for fileName: String,
    isVaulted: Bool,
    adjustment: ImageAdjustmentStore?
  ) -> UIImage? {
    guard let adjustment else { return rawImage(for: fileName, isVaulted: isVaulted) }
    let keyString = "adj|\(isVaulted)|\(fileName)|\(adjustment.cacheSignature)"
    let key = keyString as NSString
    if let cached = memoryCache.object(forKey: key) { return cached }
    guard let raw = rawImage(for: fileName, isVaulted: isVaulted) else { return nil }
    let adjusted = ExportEngine.applyImageAdjustment(raw, store: adjustment) ?? raw
    let cost = adjusted.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
    memoryCache.setObject(adjusted, forKey: key, cost: cost)
    if isVaulted { vaultedKeys.insert(keyString) }
    return adjusted
  }

  func clearVaulted() {
    for key in vaultedKeys { memoryCache.removeObject(forKey: key as NSString) }
    vaultedKeys.removeAll()
  }

  func clearAll() {
    memoryCache.removeAllObjects()
    vaultedKeys.removeAll()
  }
}
