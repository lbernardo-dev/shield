import SwiftUI
import UIKit

// MARK: - DocumentThumbnailView

struct DocumentThumbnailView: View {
  let doc: DocumentItem
  var size: CGSize = CGSize(width: 60, height: 44)
  var maxPixelSize: CGFloat = 360
  var contentMode: ContentMode = .fill
  var isVaultUnlocked: Bool = false

  @State private var image: UIImage? = nil
  @Environment(\.colorScheme) private var scheme

  private var isVaultProtected: Bool {
    doc.isVaulted && !isVaultUnlocked
  }

  var body: some View {
    ZStack {
      // Document image or vector template with redactions
      if doc.kind == .photo || doc.imageFileName != nil || (doc.pageFileNames?.isEmpty == false) {
        photoContent
      } else {
        templateContent
      }

      // Vault protection overlay: frosted glass veil and cyber-violet vault badge
      if isVaultProtected {
        vaultOverlay
      } else if doc.isLocked {
        lockedOverlay
      }
    }
    .frame(width: size.width, height: size.height)
    .clipShape(RoundedRectangle(cornerRadius: ShieldTheme.rXS))
    .overlay(
      RoundedRectangle(cornerRadius: ShieldTheme.rXS)
        .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
    )
    .task(id: thumbnailKey) {
      await loadThumbnail()
    }
  }

  private var thumbnailKey: String {
    let filename = doc.imageFileName(for: 0) ?? doc.imageFileName ?? doc.pageFileNames?.first ?? ""
    let adj = doc.imageAdjustment?.cacheSignature ?? "none"
    return
      "\(doc.id)_\(filename)_\(doc.modifiedAt.timeIntervalSince1970)_\(doc.isVaulted)_\(doc.redactions(for: 0).count)_\(adj)"
  }

  private func loadThumbnail() async {
    guard let filename = doc.imageFileName(for: 0) ?? doc.imageFileName ?? doc.pageFileNames?.first
    else { return }

    let loaded = await ThumbnailManager.shared.thumbnail(
      for: filename,
      isVaulted: doc.isVaulted,
      maxPixelSize: maxPixelSize,
      adjustment: doc.imageAdjustment
    )

    guard !Task.isCancelled else { return }
    image = loaded
  }

  private var pageSize: CGSize {
    image.map { PageLayout.pageSize(for: $0.size, in: size, filling: contentMode == .fill) } ?? size
  }

  private var photoContent: some View {
    ZStack {
      if let image {
        Image(uiImage: image)
          .resizable()
          .frame(width: pageSize.width, height: pageSize.height)

        // Scaled redactions overlay
        let redactions = doc.redactions(for: 0)
        if !redactions.isEmpty {
          Canvas { context, sz in
            for r in redactions where r.style != .blurStrong && r.style != .blurSoft {
              let rect = CGRect(
                x: r.rect.origin.x * sz.width,
                y: r.rect.origin.y * sz.height,
                width: r.rect.width * sz.width,
                height: r.rect.height * sz.height
              )
              drawMask(context: &context, rect: rect, style: r.style)
            }
          }
          .frame(width: pageSize.width, height: pageSize.height)

          BlurRedactionOverlay(redactions: redactions, size: pageSize)
        }
      } else {
        placeholderView
      }
    }
    .frame(width: size.width, height: size.height)
    .background(ShieldTheme.cardBackground(scheme))
    .clipped()
    .blur(radius: isVaultProtected ? 7 : 0)
  }

  private var templateContent: some View {
    DocumentView(
      kind: doc.kind,
      size: size,
      fields: doc.fields,
      redactions: doc.redactions(for: 0),
      watermark: doc.watermark,
      imageFileName: doc.imageFileName,
      isVaulted: doc.isVaulted,
      imageAdjustment: doc.imageAdjustment
    )
    .frame(width: size.width, height: size.height)
    .blur(radius: isVaultProtected ? 7 : 0)
  }

  /// Opaque on purpose: nothing of a Vault document shows until it is opened.
  private var vaultOverlay: some View {
    ZStack {
      ShieldTheme.sealRed.opacity(0.14)
      let badgeSize = min(size.width, size.height) * 0.56
      Circle()
        .fill(ShieldTheme.sealRed)
        .frame(width: badgeSize, height: badgeSize)
        .overlay {
          Circle()
            .strokeBorder(Color.white.opacity(0.32), lineWidth: 1)
        }
      Image(systemName: "lock.fill")
        .font(.system(size: badgeSize * 0.46, weight: .semibold))
        .foregroundStyle(.white)
    }
    .background(ShieldTheme.cardBackground(scheme))
  }

  private var lockedOverlay: some View {
    ZStack {
      Color.black.opacity(0.4)
      Image(systemName: "lock.fill")
        .font(.system(size: min(size.width, size.height) * 0.26, weight: .semibold))
        .foregroundColor(.white)
    }
    .frame(width: size.width, height: size.height)
  }

  private var placeholderView: some View {
    ZStack {
      ShieldTheme.rowBackground(scheme)
      Image(systemName: "doc.text")
        .font(.system(size: min(size.width, size.height) * 0.4, weight: .light))
        .foregroundStyle(ShieldTheme.tertiary(scheme))
    }
  }
}
