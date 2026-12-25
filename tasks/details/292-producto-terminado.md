# 292-producto-terminado

- Number: 292
- Slug: producto-terminado

## Notes

- Branch: `feat/producto-terminado`.
- Full audit & plan: `Docs/2026-12-24-auditoria-integral-y-plan.md`.
- Implemented phases 1–4 across commits `d84474b..f1abc9b`: unified OCR/editor/preview/export geometry, honest per-page export verification, multi-person/IBAN/card/QR/signature detection without inventing DNI check letters, MRZ `<<` name splitting & expiry century fix, damaged library protection & recovery, auto-lock preserving edits, single Vault authentication gate, masked/encrypted thumbnails, persistent hybrid trial (**3 calendar days or 2 clean protected exports**, whichever comes first, across Keychain + iCloud KVS `maskid.commercialAccess.v5` + StoreKit 2 `AppTransaction.shared` `originalPurchaseDate`), one-time **MaskID Pro** (Family Sharing; currently €9.99 live ESP, €6.99 target pending owner approval), merged `OCRSheetView` into unified `EditorPrivacyInspector` (3 tabs: Data / Text & OCR / Masks), shortcut & category scan-format preselection with chip auto-scroll, inline navigation headers (`Styles`, `Vault`, `All Documents`), aligned style preview masks across all 6 document templates, document-centered UI redesign, clean 2D layered masked character without legacy neon halos, Find & cover with cross-page single-step undo, recipient watermarks, multi-file Share Extension (App Group locale/theme, >8 MB downsampling, cancel while saving), redesigned widgets with App Group palette & empty-state CTA, RomeroDev Studio footer logo, and removal of Lottie, `VaultAutoLockOverlay`, `OCRSheetView`, `AppIconPickerView`, profile email/phone UI, and +15-day feedback trial extension.
- Final verification & release staging (`1.2.0`, build `10202026122502`, 2026-12-25):
  - `ShieldTests`: **233/233 pass** in 32 suites (73.7s, `build/unit-tests-2.log`); `ImportPipelineTests` **6/6 pass** after `.mappedIfSafe` fallback.
  - `ShieldUITests`:
    - `iPhone 18 Pro`: **66/66 app-side tests pass** (`build/ui-iphone.log` 60/66, fixed all 6 failures in `f1abc9b` and re-verified `testHomePrimaryActionOpensDocumentIntake`, `testPrimaryTabNavigationAndCaptureDismissal`, `testSettingsBackReturnsToRootWithOneTap`, `testSettingsNavigationRespondsToSingleTaps`, `testOCRAccessibilityInEnglishAndSpanish`, `testCustomProtectionProfileExposesItsCompleteSafePolicy`, and `testProtectionProfilesSupportCRUDAndPersistAcrossRelaunch`; 6 skipped for iPad/Duo).
    - `iPad Pro 13-inch (M5)`: **12/12 pass** (including all 7 a11y audits, landscape paywall, wide inspector layout, and `testIPadToolbarScanActionOpensDocumentIntake`).
    - `iPhone Duo`: **5/6 app-side pass** (`testDuoScanReviewActionsUseReservedRightRail`, `testDuoEditorActionsAndToolsStayInTheirAdaptiveRegions`, `testEditorInspectorAdaptsToWideOrientation`, `testEditorAccessibilityInEnglishAndSpanish`, and `testHomeAccessibilityInEnglishAndSpanish` zero clipping after `DocumentRow` fix; `testDuoHomeKeepsBrandProfileAndPrimaryActionVisible` skipped while folded). Only failure: `testDuoClosedEditorKeepsContentInsideTheSafeArea` — iOS 27 OS-level native `Menu` popover width (`442 > 387`) extending into Duo's right rail; all MaskID app controls passed.
  - Release build `1.2.0 (10202026122502)` archived & exported with PCC-capable profile `7abe1815-8cb4-4adc-aa6e-eabc7a44fe37` → `.asc/artifacts/MaskID-1.2.0-10202026122502.ipa` (**53,272,040 bytes** vs `1.1.8` `55,810,947` bytes, **-2.54 MB / -4.5%**).
  - `scripts/app_store_preflight.sh --local` & `scripts/audit_ipa.sh` passed (`com.apple.developer.private-cloud-compute=true`, `get-task-allow=false`, `icloud-container-environment=Production`, `ubiquity-kvstore-identifier` present).
  - Base-theme (`MaskID Original`, light mode, events off, `9:41`) screenshots: 80 fresh ASO creatives (`iphone-6.9` `1320×2868`, `iphone-6.1` `1206×2622`, unfolded landscape `iphone-duo` `2853×2007` via `--display=3`, `ipad-13` `2064×2752` × `es-ES`/`en-US`) generated, visually reviewed across all 8 contact sheets (caught & recaptured `es-ES/05-ocr-fields.png` after shared-sim interference).
  - Web worktree `build/web` (`feat/mascot-guides`, local commit **`5646b18`**, NOT pushed/deployed; `/Volumes/SSD/DESARROLLO/WEB/romerodevstudio` untouched): updated MaskID generator data/templates for 3-day/2-export persistent trial, live €9.99 price, legal disclosures, mascot tips/animations intact, reframed all 14 device mockups + 10 screen thumbs from fresh 1.2.0 base-theme captures (including open landscape Duo `2853×2007`), `verify_site.py` passed (`187` HTML pages, `0` errors).
  - Canonical metadata `metadata/version/1.2.0/{es-ES,en-US}.json` validated (`validate_release_metadata.py` **12/12 PASS**).
  - ASC draft `7a8013c4-cc7c-4a97-96c3-3a1ff874a510` staged (`1.2.0`, `PREPARE_FOR_SUBMISSION`, NOT submitted):
    - Build `10202026122502` (`a3b43290-ff3e-4671-8768-3a6fa9a850df`, `VALID`) uploaded and attached.
    - `es-ES` (`441fa91a-6daa-41fc-af70-7552897b98e6`), `en-US` (`e2b5eb17-df5d-46d5-bdde-36fefb511b71`), and review notes (`217ecd4d-e57d-46e3-b2f5-9ab8b8cd154d`, 1617 chars) updated.
    - **80/80 screenshots** (`APP_IPHONE_61`, `APP_IPHONE_67`, `APP_IPHONE_DUO`, `APP_IPAD_PRO_3GEN_129` × `es-ES`/`en-US`) verified **`COMPLETE`**.
- Pending external / owner-confirmed items:
  - Change live ASC IAP `6791491284` (`com.romerodev.shield.pro.lifetime.unlock`) price from `9.99 EUR` → `6.99 EUR` ESP (price point `eyJzIjoiNjc5MTQ5MTI4NCIsInQiOiJFU1AiLCJwIjoiMTAwODgifQ`, proceeds `4.89 EUR`) and sync `build/web/tools/data/clean_iaps.json` + rebuild web.
  - Physical iPhone test (camera, Face ID, iCloud across 2 devices, widgets, Share Extension — confirm before installing over owner data).
  - Sandbox StoreKit purchase/restore/refund test with owner Apple ID.
  - CI workflow (`quality.yml`) triggers on PR / push to `main`.
  - Submit `1.2.0 (10202026122502)` for App Review in ASC (draft staged, NOT submitted).
  - Merge/push/deploy web branch `feat/mascot-guides` (committed locally only at `5646b18`).
  - Temporary files cleanup (`./scripts/clean.sh --all`, preserving `build/web`) awaits explicit owner confirmation per `AGENTS.md`.
