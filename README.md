# MaskID

MaskID is a local-first iOS and iPadOS workspace for masking sensitive document
data, reviewing the result page by page, and exporting a flattened protected
copy. Import PDFs and images, use on-device text recognition as a review aid,
adjust each mask, add a recipient watermark, and inspect the copy before you
share it.

## Development

- Xcode 27.3+ / iOS 27.3 SDK (iOS 18.0 deployment target).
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

## Release 1.3.0 highlights (in progress)

- **New copy for… and Delivered copies:** Reuse a saved document for another
  recipient, and keep an encrypted, device-only record of what was handed over
  (`DeliveredCopyStore`; never the image).
- **Password-protected PDFs:** Unlocked on the device; the password is not kept.
- **First use:** Three onboarding steps, no PIN and no activation screen; the
  trial starts by itself.
- **Ventanilla redesign:** New visual direction across Home, editor, scan
  review, capture, batch queue, export stamp, Vault boxes, styles, onboarding,
  paywall, Settings, PIN, widgets, and Share Extension.
- **Expandable editor tabs:** Icon-only tabs expand to show the active tool's
  label; masks apply like tape from left to right; Metal reading light sweeps
  the page while analyzing.
- **Pro app icons:** Refined original icon plus 7 Pro variants (and seasonal
  Halloween icon for Pro), selectable in Settings › Themes. Free users always
  keep the default icon.
- **Studio screens:** What's New (once per version), App Store update sheet
  (active icon for Pro, default for Free, 7-day reminder cadence), folded
  support User ID row in Settings › Help, and "The studio" screen listing
  RomeroDev's other apps. Support and privacy emails unified on
  `support@romerodevstudio.com`.

## Monetization and access

- New installs get a persistent internal trial of **3 protected documents**,
  with no day limit (`AccessConfiguration`). Re-exporting an already-protected
  document or exporting without masks does not consume the trial. It is not an
  App Store trial, asks for no card, and never creates an automatic charge or
  renewal.
- Trial state is persisted monotonically across Keychain
  (`kSecAttrAccessibleAfterFirstUnlock`) and iCloud KVS (v6 record storing
  which documents were protected, without dates or `AppTransaction`), so
  reinstalling does not reset the trial. Prior unpaid installs receive a
  one-time fresh trial on upgrade.
- After temporary access ends, **MaskID Pro** is offered as a single
  non-consumable one-time purchase (`com.romerodev.shield.pro.lifetime.unlock`,
  **€9.99** in Spain, Family Sharing enabled). Localized prices always come
  from StoreKit / RevenueCat at runtime.
- Legacy subscriptions (`monthly`, `annual`, `annual.event`) are retired from
  sale; existing subscribers keep the terms Apple showed at purchase.
- When temporary access ends without Pro, users keep access to view, export,
  and delete their saved documents, restore purchases, contact support, and
  read legal information.

## Product limits

- Trial state combines local Keychain and iCloud KVS (aggregate state only, no
  document content) without a MaskID account. Offline/no-iCloud environments
  limit cross-device reconciliation.
- CloudKit document sync is optional (Pro) and excludes the Vault, which stays
  encrypted on the device only.
- On-device text recognition and optional Apple Private Cloud Compute second
  passes (text-only, confirmed before every request) are review aids and can
  miss sensitive data. Always inspect every exported page before sharing.

## Review and feedback

The event-driven App Store review and private feedback system is documented in
[Docs/REVIEW_FEEDBACK_SYSTEM.md](Docs/REVIEW_FEEDBACK_SYSTEM.md) and
[Docs/REVIEW_FEEDBACK_EVENT_MAP.md](Docs/REVIEW_FEEDBACK_EVENT_MAP.md).
