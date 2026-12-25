# 292-producto-terminado

- Number: 292
- Slug: producto-terminado

## Notes

- Branch: `feat/producto-terminado`.
- Full audit & plan: `Docs/2026-12-24-auditoria-integral-y-plan.md`.
- Implemented phases 1–4 across commits `d84474b..34c9762`: unified OCR/editor/preview/export geometry, honest per-page export verification, multi-person/IBAN/card/QR/signature detection without inventing DNI check letters, damaged library protection & recovery, auto-lock preserving edits, single Vault authentication gate, masked/encrypted thumbnails, unified 15-day internal access + one-time **MaskID Pro** (€9.99 ES, Family Sharing), document-centered UI redesign, layered 2D masked character (Full/Subtle/Hidden), Find & cover with cross-page single-step undo, recipient watermarks, Share Extension multi-file support, widget/control actions, RomeroDev Studio footer logo, and removal of Lottie & unused code/strings.
- Final verification fixes (2026-12-25):
  - `DNISpainView.drawDNI`, `DocumentFieldBoxes.dniESP`, `AutoRedactions.suggested(for: .dniESP)` and `EnhancementFeaturesTests` aligned so `12/11/2031` stays clear above MRZ.
  - `OCRSheetView` opens at `.large` detent; `documentTitle` hides `saveButton` when already saved (`14pt`, no truncation); `DockTabs` labels at `10pt`; `OBTitle` splits explicit `\n` lines; `PINScreen` / `OBSecuritySetupView` progress dots expose `>= 44×44pt` accessibility bounds; `scanReview.preview.image` gets localized accessibility label; `BatchRedactView` selected card contrast, `"page"`/`"página"` singular, `24×24pt` icon frame and modal accessibility hiding on base workspace when ASO overlays show.
  - `ShieldTests`: **225/225 pass** (including `twentyPagePDFBenchmark`: `42.8 s`, RSS `844.4 MB → 1505.1 MB`, `delta 660.8 MB`, `20/20` pages detected off main actor in Debug simulator).
  - `ShieldUITests`: **27/27 pass on iPhone 18 Pro**; **12/13 pass on iPad Pro 13-inch (M5)** (11/11 accessibility audits + landscape paywall pass; `testIPadToolbarScanActionOpensDocumentIntake` found `capture.close` existing but `isHittable == false` immediately on presentation); **iPhone Duo** (`editor` adaptive regions & `scan-review` rail pass; `testDuoHomeKeepsBrandProfileAndPrimaryActionVisible` skipped while folded; `testDuoClosedEditorKeepsContentInsideTheSafeArea` passed all app controls, only native OS `Menu` popover extended into right rail `442 > 387`).
  - Release build `1.2.0 (10202026122501)` archived & exported with PCC-capable profile `7abe1815-8cb4-4adc-aa6e-eabc7a44fe37`; `scripts/audit_ipa.sh` passed (`com.apple.developer.private-cloud-compute=true`, `get-task-allow=false`, `icloud-container-environment=Production`).
  - IPA size: `53,288,419` bytes vs `1.1.8` `55,810,947` bytes (**-2.52 MB / -4.5%**).
  - Base-theme (`MaskID Original`) screenshots: 80 ASO creatives (`iphone-6.9`, `iphone-6.1`, `iphone-duo` `1398×2034`, `ipad-13`, ES & EN) generated & visually reviewed; web raw captures including open landscape `iPhone Duo` (`2853×2007`, ES & EN) imported and reframed in `build/web` (`feat/mascot-guides`, commit `d9ee2b7`, local verification `errors []`).
  - ASC draft `7a8013c4-cc7c-4a97-96c3-3a1ff874a510` staged (`1.2.0`, `PREPARE_FOR_SUBMISSION`, NOT submitted): `app-info` & `version` localizations (`es-ES`, `en-US`) and review notes updated, build `10202026122501` (`3c0771d5-6666-427c-85f8-bcbe4308fd9a`, `VALID`) attached, and 80/80 screenshots (`APP_IPHONE_67`, `APP_IPHONE_61`, `APP_IPHONE_DUO`, `APP_IPAD_PRO_3GEN_129` × `es-ES`/`en-US`) verified `COMPLETE`.
- Pending external / owner-confirmed items:
  - Physical iPhone test (camera, Face ID, iCloud between 2 devices, widgets, Share Extension).
  - Sandbox StoreKit purchase/restore/refund test with owner Apple ID.
  - CI workflow (`quality.yml`) triggers on PR / push to `main`.
  - Submit `1.2.0` for App Review in ASC (draft staged, NOT submitted).
  - Merge/push/deploy web branch `feat/mascot-guides` (committed locally only).
  - Temporary files cleanup (`./scripts/clean.sh --all`) awaits explicit owner confirmation per `AGENTS.md`.
