# Changelog

## 1.3.1 — build 10312027010201 — in preparation (`main`)

- **Full red Vault button & matching seals:** On iPhone (iOS 26+), replaced the
  native tab bar with a persistent Liquid Glass floating footer keeping all
  three tabs mounted with stable identity and a completely red-tinted Vault
  button (`ShieldTheme.sealRed`), matching the iOS 18 `ShieldTabBar` fallback.
  Vaulted rows in Home now use seal-red folder tabs and wax-seal lock badges.
- **Pinpoint manual loupe:** Fixed `PrecisionLoupeView` centering so the pixel
  under your finger stays dead center in the crosshair reticle, added a clean
  clipped backdrop, and upgraded the reticle to high-contrast dual-layer white
  and seal red (readable over light paper, photos, and dark masks). Added
  `precisionLoupeCentersFocalPoint` unit test.
- **Mask style prompt for existing masks:** Changing the default mask style
  while masks with another style exist now asks whether to update existing
  masks (this page, entire document, or new masks only) as a single undoable
  step, leaving the selection unchanged if cancelled.
- **Lighter gradient footers & stronger contrast:** Removed hard horizontal
  borders and solid slabs from `ShieldStickyFooter`, export footers,
  onboarding, and the floating tab bar in favor of compact top-to-bottom fades
  that stay opaque behind links and text. Tightened Paywall CTA height,
  improved inactive tab contrast, added white-on-`sealRed` check in
  `ContrastTests`, and unified `DockIconAction` sheet/editor headers.
- **UX & performance polish (task 294 + 295):** Uncropped `.fit` document
  thumbnails, `Recientes` count pill, animated OCR analyzing dock bar,
  centered multi-page `pageBar`, bordered avatar with camera badge and local
  privacy note in Profile, shorter filter chips (`Todas` / `Con datos` /
  `Limpias`) and `Carnet`, RAM preview/adjusted-thumbnail caches purged on
  lock/background/deleteAll, lazy lists, cancellable Vault inactivity task,
  one-tap `Tapar los N restantes` preflight action, filtered delivered copies
  with 5s undo and metadata-only CSV share, authentic blurred style previews,
  and zero Swift 6 warning in `WatermarkLayoutCache`.

## 1.3.0 — build 10302026122901 — 2026-12-29 (published)

- **Trial & access (v6):** Replaced the 3-day / 2-export calendar trial with
  **3 protected documents and no day limit**. Removed `AppTransaction`
  original-date gating, avoided counting re-exports or mask-free exports,
  granted prior unpaid installs a fresh trial once, and preserved unused trial
  documents after a temporary Pro grant ends.
- **Profiles that do what they say:** Each profile now covers every page and its
  watermark in one undo step. Rental, hotel and marketplace also cover the
  photo; those three plus employment and banking cover the signature. Hotel
  covers the expiry date, and every built-in profile covers the
  machine-readable zone. MaskID says so when it cannot find the photo or the
  signature a profile promises.
- **New copy for…:** A document that is already saved can be prepared again for
  another purpose and recipient without importing it twice. Manual masks stay,
  suggested ones are rebuilt for the new purpose, and every page goes back to
  review.
- **Delivered copies:** Each export is added to an encrypted, device-only list
  with the recipient, purpose, date, format and which types of data stayed
  visible. It never stores the image. It can be searched and deleted.
- **Advice with its source:** The hotel profile explains what a Spanish
  accommodation may ask for, citing the AEPD notice of 17 June 2025.
- **Password-protected PDFs:** MaskID asks for the password, unlocks the file on
  the device and never stores the password.
- **Shorter first use:** Three steps from opening the app to choosing a
  document. The PIN is requested only when the Vault needs it, and the trial
  starts by itself. Home shows how many free documents are left.
- **Honest counters:** The editor and the export sheet now share one rule to
  decide whether a detected value is covered, so both show the same number.
- **Ventanilla redesign:** Rebuilt the editor and extended the new design
  direction across Home, capture, scan review, batch queue, export stamp,
  Vault, styles, onboarding, paywall, Settings, PIN, widgets, and Share
  Extension. Added icon-only expandable editor tabs and Metal reading light
  analysis sweep.
- **App icons & studio screens:** Refined the original icon, added 7 Pro
  alternate icons with a picker in Settings › Themes, kept Free users on the
  original icon during seasonal events, and added What's New, App Store update
  sheet, folded User ID row in Settings › Help, and "The studio" screen.
- **Crash on iPad:** Tapping a button that removes itself, such as deleting a
  delivered copy, could close the app. Every button shared the cause: the touch
  feedback asked for the position of a view that was already gone.
- **Large text and iPhone Duo:** The batch summary scrolls and no longer splits
  words at the largest sizes, singular counts read correctly, and Home's
  purposes and the paywall character stay clear of the open Duo's side bar.
- **Fixes & hygiene:** Avoided duplicating the "Cover all" action when the side
  inspector is visible on iPad/Duo; unified support and legal emails on
  `support@romerodevstudio.com` (including `AppEngagementKit`); removed unused
  quota/onboarding archetype string keys and leftover savings calculations; fixed
  the feedback throttle key; CI now uses Xcode 27.3; fixed Xcode 27.3 ternary compile
  error in `SettingsView`.

## 1.2.0 — build 10202026122601 — 2026-12-26 (published)

- **Cloud providers:** Google Drive and Dropbox documents now open through the
  iOS Files picker. MaskID no longer signs in to those accounts or stores tokens.
- **iCloud:** Sync uses its own record zone, so it no longer depends on a
  queryable index in production. Turning it on rolls back if the first sync fails.
- **Fixes:** Home navigation bar keeps its background on scroll, the privacy
  cover no longer flashes during Face ID, and temporary files are cleared only
  once per launch.

- **Protection and geometry:** Fixed coordinate alignment on rotated pages and
  unified geometry across canvas, thumbnails, export preview, and flattened
  PDF/image export. Fixed `DNISpainView` row spacing so the expiry date no
  longer overlaps the MRZ band, and aligned preview masks in `StyleGalleryView`
  across all 6 document templates.
- **Honest export:** Shows per-page review status, warns about pending pages or
  visible sensitive details, and only reports verification when every page has
  been reviewed. Added `.secure` dot-grid export matching preview and off-main
  rendering/adjustments.
- **Detection:** Detects multiple people/fields per page, IBANs and cards with
  trailing text, addresses, QR/barcodes on rotated photos, and suggests
  signatures for review without inventing ID check letters. Fixed MRZ `<<`
  name splitting and expiration century handling (`2036`). Manual masks are
  never removed by detection or mode switches.
- **Unified Inspector & shortcuts:** Merged `OCRSheetView` into a 3rd OCR/MRZ
  tab inside `EditorPrivacyInspector`. Purpose shortcuts and library categories
  now preselect the matching scan format and scroll the chip into view.
- **Security and data:** Single authentication gate for the Vault, no PIN
  creation bypass after failed Face ID, encrypted/masked thumbnails, lock screen
  over sheets and app switcher, damaged library protection and recovery,
  deletions remembered in iCloud, and Vault excluded from iCloud sync.
- **New features:** Recipient watermarks ("Only for... · purpose · date") and
  document-wide "Find & cover" with single-step undo across pages.
- **Design & character:** Document-centered redesign across every screen,
  inline navigation headers on Styles, Vault, and All Documents, bottom tool
  dock, adaptive iPad and iPhone Duo split layout, system appearance option,
  improved light-mode contrast across Base and Halloween themes, clean 2D
  layered masked character without legacy neon halos, and RomeroDev Studio
  footer logo. Removed `VaultAutoLockOverlay`, `OCRSheetView`,
  `AppIconPickerView`, and profile email/phone UI.
- **Share Extension, widgets & accessibility:** Multi-file Share Extension with
  App Group locale/theme, >8 MB downsampling and cancel while saving,
  redesigned widgets with App Group palette and empty-state CTA, Dynamic Type
  fixes, reduced-motion respect, gated haptics, and 44 pt hit targets.
- **Offer unified:** Persistent hybrid trial of **3 calendar days or 2 clean
  protected exports** (whichever comes first), stored monotonically across
  Keychain (`kSecAttrAccessibleAfterFirstUnlock`), iCloud KVS
  (`maskid.commercialAccess.v5`), and StoreKit 2 `AppTransaction`
  (`originalPurchaseDate`), with no card or auto-renewal, followed by
  **MaskID Pro** one-time purchase (**€9.99** in Spain, Family Sharing
  enabled). Retired subscriptions removed from sale while honoring prior Apple
  transactions.
- **Cleanup:** Removed Lottie, +15-day feedback trial extension, and unused
  code/strings.

## 1.1.7 — build 1172026110801 — 2026-11-08 (published)

- Introduced temporary full access and read-only recovery model.
- Improved navigation, accessibility, access-boundary saving, and export
  review.
