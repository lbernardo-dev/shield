# Changelog

## 1.2.0 — build 10202026122502 — 2026-12-25 (release candidate staged locally; not submitted)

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
