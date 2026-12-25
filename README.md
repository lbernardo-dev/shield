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
- Unified Privacy Inspector combining Detections, Mask controls, and OCR/MRZ
  analysis in one sheet/pane (`OCRSheetView` merged into `EditorPrivacyInspector`).
- Purpose shortcuts ("What is the copy for?") and library categories preselect
  the matching document scan format automatically, scrolling the chip into view.
- Inline navigation headers on Styles, Vault, and All Documents to maximize
  workspace height, plus aligned mask previews across all document templates.
- Find and cover a word across every page in one undoable step, and add a
  copy watermark naming the recipient, purpose, and date.
- Layered 2D masked character guiding analysis, empty states, Vault, lock, and
  export outcomes (Configurable: Full, Subtle, or Hidden).
- Single authentication gate for the Vault, masked/encrypted thumbnails, and
  recovery alerts for damaged libraries.

## Monetization and access

- New installs get a persistent internal trial of **3 calendar days or 2 clean
  protected exports**, whichever comes first (`AccessConfiguration`). It is not
  an App Store trial, asks for no card, and never creates an automatic charge
  or renewal.
- Trial state is persisted monotonically across three layers — Keychain
  (`kSecAttrAccessibleAfterFirstUnlock`), iCloud KVS
  (`maskid.commercialAccess.v5`), and StoreKit 2 `AppTransaction.shared`
  (`originalPurchaseDate`, for `originalAppVersion >= "1.2.0"`) — so
  reinstalling does not reset the trial.
- After temporary access ends, **MaskID Pro** is offered as a single
  non-consumable one-time purchase (`com.romerodev.shield.pro.lifetime.unlock`,
  Family Sharing enabled). Live App Store Connect price is currently **€9.99**
  in Spain; the planned target price is **€6.99** pending owner approval
  (price point `eyJzIjoiNjc5MTQ5MTI4NCIsInQiOiJFU1AiLCJwIjoiMTAwODgifQ`).
  Localized prices always come from StoreKit / RevenueCat at runtime.
- Legacy subscriptions (`monthly`, `annual`, `annual.event`) are retired from
  sale; existing subscribers keep the terms Apple showed at purchase.
- When temporary access ends without Pro, users keep access to view, export,
  and delete their saved documents, restore purchases, contact support, and
  read legal information.

## Product limits

- Trial state combines local Keychain, iCloud KVS (aggregate state only, no
  document content), and Apple's `AppTransaction` original purchase date
  without a MaskID account. Local clock rollbacks do not reset access, though
  offline/no-iCloud environments limit cross-device reconciliation.
- CloudKit document sync is optional (Pro) and excludes the Vault, which stays
  encrypted on the device only.
- On-device text recognition and optional Apple Private Cloud Compute second
  passes (text-only, confirmed before every request) are review aids and can
  miss sensitive data. Always inspect every exported page before sharing.

## Review and feedback

The event-driven App Store review and private feedback system is documented in
[Docs/REVIEW_FEEDBACK_SYSTEM.md](Docs/REVIEW_FEEDBACK_SYSTEM.md) and
[Docs/REVIEW_FEEDBACK_EVENT_MAP.md](Docs/REVIEW_FEEDBACK_EVENT_MAP.md).
