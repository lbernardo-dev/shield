# MaskID — App Store metadata (1.2.0)

> From 1.3.0 the trial is **3 protected documents with no day limit** (`AccessRecord` v6); figures below describe 1.2.0. Current listing texts live in `metadata/version/1.3.0/`.

Status: canonical 1.2.0 candidate prepared for App Store Connect draft (`7a8013c4-cc7c-4a97-96c3-3a1ff874a510`, build `10202026122502`).

Canonical JSON files live in:
- `metadata/app-info/es-ES.json`
- `metadata/app-info/en-US.json`
- `metadata/version/1.2.0/es-ES.json`
- `metadata/version/1.2.0/en-US.json`

Validated with `python3 scripts/validate_release_metadata.py metadata --version 1.2.0` (all fields PASS).

## App record

- App ID: `6790398619`
- Bundle ID: `com.romerodev.shield`
- Primary locale: `en-US`
- Categories: Utilities (primary), Productivity (secondary)
- Age rating: 4+
- Release type: Manual

## Offer & products

- **Temporary access:** **3 calendar days or 2 clean protected exports** (whichever comes first) of persistent internal full access (`AccessConfiguration`, Keychain + iCloud KVS `maskid.commercialAccess.v5` + StoreKit 2 `AppTransaction.shared`), no card, no App Store trial, no automatic renewal.
- **One-time purchase:** **MaskID Pro** (`com.romerodev.shield.pro.lifetime.unlock`, non-consumable, Family Sharing enabled, **€9.99** confirmed in Spain). No hardcoded euro prices in customer-facing metadata.
- **Retired subscriptions:** `com.romerodev.shield.pro.monthly`, `com.romerodev.shield.pro.annual`, and `com.romerodev.shield.pro.annual.event` are `DEVELOPER_REMOVED_FROM_SALE` in App Store Connect; prior Apple transactions are honored under Apple's original terms.
- **After expiry without Pro:** saved documents stay viewable, exportable, and deletable; purchase restore, support, and legal pages remain accessible.

## URLs

- Spanish marketing: `https://romerodevstudio.com/apps/maskid/`
- Spanish support: `https://romerodevstudio.com/apps/maskid/soporte/`
- Spanish privacy: `https://romerodevstudio.com/apps/maskid/privacidad/`
- Spanish terms: `https://romerodevstudio.com/apps/maskid/terminos/`
- English marketing: `https://romerodevstudio.com/en/apps/maskid/`
- English support: `https://romerodevstudio.com/en/apps/maskid/support/`
- English privacy: `https://romerodevstudio.com/en/apps/maskid/privacy/`
- English terms: `https://romerodevstudio.com/en/apps/maskid/terms/`

## App Review notes

MaskID does not require an account or login.

1. New installs receive a persistent internal trial of **3 calendar days or 2 clean protected exports**, whichever comes first (not an App Store trial, no card, no auto-renewal). Trial state persists across Keychain, iCloud KVS (`maskid.commercialAccess.v5`, aggregate state only), and StoreKit 2 `AppTransaction.shared` (`originalPurchaseDate`).
2. After temporary access ends, the sole in-app purchase offered is **MaskID Pro** (`com.romerodev.shield.pro.lifetime.unlock`), a non-consumable one-time purchase with Family Sharing. Monthly and annual subscriptions have been discontinued for new sales.
3. Core workflow: purpose shortcuts preselect the matching document scan format automatically. Open a document to use the unified Privacy Inspector (Detections, Mask controls, and OCR/MRZ tabs merged in one place), optionally use "Find & cover" across all pages, optionally add a recipient watermark, and export a flattened PDF or image with honest per-page review status.
4. Optional Apple Private Cloud Compute second pass: only triggered when the user taps to run it after local OCR leaves fields missing, sends OCR text only (never images or files), and asks for confirmation before every request.
5. Vault: local-only encrypted storage gated by Face ID or PIN; excluded from optional Pro iCloud sync.
6. Share Extension: share one or more images/PDFs from Photos or Files to MaskID.
7. Optional product analytics (Firebase Analytics) is disabled by default and configurable under Settings > Security & privacy. Firebase Crashlytics reports technical crash diagnostics separately.
