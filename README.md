# MaskID

MaskID is a local-first iOS and iPadOS workspace for masking sensitive document
data, reviewing the result page by page, and exporting a flattened protected
copy. Import PDFs and images, use on-device text recognition as a review aid,
adjust each mask, add a recipient watermark, and inspect the copy before you
share it.

## Development

- Xcode 27.2+ / iOS 27.3 SDK (iOS 18.0 deployment target).
- Targets: `Shield` (`com.romerodev.shield`), `ShareExtension`, and
  `ShieldWidgetExtension`. No Watch, macOS, tvOS, or Live Activities target.
- Resolve packages with
  `xcodebuild -resolvePackageDependencies -project Shield.xcodeproj -scheme Shield`.
- Run the simulator tests with
  `xcodebuild test -project Shield.xcodeproj -scheme Shield -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -only-testing:ShieldTests`.
- Product code is organized around SwiftUI views, view models, local encrypted
  document storage, StoreKit 2 / RevenueCat access, optional private CloudKit
  sync, and optional user-confirmed Apple Private Cloud Compute (text-only
  second pass). Keep document contents out of logs and analytics.

## Release 1.2.0 highlights

- Redesigned editor and workspace centered on the document with a bottom tool
  dock and adaptive side-by-side layout on iPad and iPhone Duo.
- Honest export verification: per-page review status, warnings for uncovered
  sensitive details, and verification only when every page has been checked.
- Unified geometry across editor, thumbnails, preview, and flattened PDF/image
  export; rotated pages and QR/barcode detection are aligned with the page.
- Find and cover a word across every page in one undoable step, and add a
  copy watermark naming the recipient, purpose, and date.
- Layered 2D masked character guiding analysis, empty states, Vault, lock, and
  export outcomes (Configurable: Full, Subtle, or Hidden).
- Single authentication gate for the Vault, masked/encrypted thumbnails, and
  recovery alerts for damaged libraries.

## Monetization and access

- New installs may activate **15 calendar days** of internal full access
  (`AccessConfiguration`). This is not an App Store trial, asks for no card,
  and never creates an automatic charge or renewal.
- After temporary access ends, **MaskID Pro** is offered as a single
  non-consumable one-time purchase (`com.romerodev.shield.pro.lifetime.unlock`,
  **€9.99** in Spain, Family Sharing enabled). Localized prices come from
  StoreKit / RevenueCat.
- Legacy subscriptions (`monthly`, `annual`, `annual.event`) are retired from
  sale; existing subscribers keep the terms Apple showed at purchase.
- When temporary access ends without Pro, users keep access to view, export,
  and delete their saved documents, restore purchases, contact support, and
  read legal information.

## Product limits

- The access period is stored locally in the Keychain and is not backed by a
  MaskID account. Keychain state and local clock changes do not provide an
  absolute anti-reset or trusted-time guarantee.
- CloudKit document sync is optional (Pro) and excludes the Vault, which stays
  encrypted on the device only.
- On-device text recognition and optional Apple Private Cloud Compute second
  passes (text-only, confirmed before every request) are review aids and can
  miss sensitive data. Always inspect every exported page before sharing.

## Review and feedback

The event-driven App Store review and private feedback system is documented in
[Docs/REVIEW_FEEDBACK_SYSTEM.md](Docs/REVIEW_FEEDBACK_SYSTEM.md) and
[Docs/REVIEW_FEEDBACK_EVENT_MAP.md](Docs/REVIEW_FEEDBACK_EVENT_MAP.md).
