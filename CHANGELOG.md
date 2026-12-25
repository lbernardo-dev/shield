# Changelog

## 1.2.0 — build 10202026122501 — 2026-12-25 (release candidate staged locally; not submitted)

- **Protection and geometry:** Fixed coordinate alignment on rotated pages and
  unified geometry across canvas, thumbnails, export preview, and flattened
  PDF/image export. Fixed `DNISpainView` row spacing so the expiry date no
  longer overlaps the MRZ band.
- **Honest export:** Shows per-page review status, warns about pending pages or
  visible sensitive details, and only reports verification when every page has
  been reviewed.
- **Detection:** Detects multiple people/fields per page, IBANs and cards with
  trailing text, addresses, QR/barcodes on rotated photos, and suggests
  signatures for review without inventing ID check letters. Manual masks are
  never removed by detection or mode switches.
- **Security and data:** Single authentication gate for the Vault, no PIN
  creation bypass after failed Face ID, encrypted/masked thumbnails, lock screen
  over sheets and app switcher, damaged library protection and recovery,
  deletions remembered in iCloud, and Vault excluded from iCloud sync.
- **New features:** Recipient watermarks ("Only for... · purpose · date") and
  document-wide "Find & cover" with single-step undo across pages.
- **Design & character:** Document-centered redesign across every screen,
  bottom tool dock, adaptive iPad and iPhone Duo split layout, system
  appearance option, improved light-mode contrast, layered 2D masked character
  with Full / Subtle / Hidden preference, and RomeroDev Studio footer logo.
- **Share Extension, widgets & accessibility:** Multi-file Share Extension with
  clear outcomes, fixed widget/control actions, redesigned widgets, Dynamic
  Type fixes, and 44 pt hit targets.
- **Offer unified:** 15 calendar days of internal full access (no card or
  auto-renewal) followed by **MaskID Pro** one-time purchase (€9.99 in Spain,
  Family Sharing enabled). Retired subscriptions removed from sale while
  honoring prior Apple transactions.
- **Cleanup:** Removed Lottie and unused code/strings.

## 1.1.7 — build 1172026110801 — 2026-11-08 (published)

- Introduced temporary full access and read-only recovery model.
- Improved navigation, accessibility, access-boundary saving, and export
  review.
