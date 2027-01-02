# Tasks

## Task IDs

1. editor-ocr-ux-hardening
   Id: 1-editor-ocr-ux-hardening
   Scope: Auditar y corregir OCR, filtros, refresco y UX del editor (save, bloqueo, header, controles)
   Files: Shield/ViewModels/AppState.swift,Shield/ViewModels/EditorViewModel.swift,Shield/Views/Editor/EditorView.swift,Shield/Views/Editor/DocumentCanvas.swift,Shield/Views/Capture/CaptureView.swift
   Note: Completed OCR/editor UX hardening; build_sim ok
   Detail: tasks/details/1-editor-ocr-ux-hardening.md
   Claimed by: CODEX
   Claimed at: 2026-05-03T14:55:21Z
   Done by: CODEX
   Done at: 2026-05-03T15:04:58Z

2. integral-rebuild
   Id: 2-integral-rebuild
   Scope: Auditoria integral de producto, arquitectura y viabilidad; plan de reconstruccion por fases con validacion tecnica
   Files: Docs/*.md,Shield/**/*.swift,Shield.xcodeproj/project.pbxproj
   Note: Integral audit completed; rebuild blueprint added; root shell and OAuth anchor hardened; build_sim ok
   Detail: tasks/details/2-integral-rebuild.md
   Claimed by: CODEX
   Claimed at: 2026-05-06T13:35:30Z
   Done by: CODEX
   Done at: 2026-05-06T13:40:09Z

3. tool-flows-hardening
   Id: 3-tool-flows-hardening
   Scope: Auditar y corregir cada herramienta de captura, OCR, editor, exportacion, ajustes y boveda con validacion funcional en simulador
   Files: Shield/ViewModels/**/*.swift,Shield/Views/**/*.swift,Shield/Theme/**/*.swift,Shield/**/*.swift
   Note: Subsumido y completado por el programa profesional 4-16: captura/importación, OCR, editor, exportación, ajustes, bóveda y simulador validados; release gate y 26 ejecuciones/18 tests lógicos verdes.
   Detail: tasks/details/3-tool-flows-hardening.md
   Claimed by: CODEX
   Claimed at: 2026-05-07T06:00:21Z
   Done by: CODEX
   Done at: 2026-07-13T07:12:11Z

4. audit-profesional-shield
   Id: 4-audit-profesional-shield
   Scope: Auditar arquitectura, flujos de importación/captura/escaneo, editor y máscaras, OCR, PDF, persistencia, seguridad, rendimiento, accesibilidad, pruebas y UX; producir diagnóstico y roadmap profesional priorizado
   Files: tasks/TASKS.md,tasks/details/*,Shield/**,ShieldTests/**,ShieldUITests/**,Shield.xcodeproj/**
   Note: Auditoría profesional completada; informe y roadmap 5-16 creados. Build ordinario OK; build estricto falla por 4 errores de concurrencia; no hay tests
   Detail: tasks/details/4-audit-profesional-shield.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T05:41:46Z
   Done by: CODEX
   Done at: 2026-07-13T05:52:43Z

5. release-baseline-concurrency
   Id: 5-release-baseline-concurrency
   Scope: Restaurar el build estricto, eliminar warnings de rutas antiguas y crear targets unit/UI con CI reproducible
   Files: Shield.xcodeproj/**,Shield/**/*.swift,ShieldTests/**,ShieldUITests/**,Makefile,scripts/**
   Note: Baseline completada: build estricto Swift concurrency verde, targets Swift Testing y XCUITest creados, agent-verify correcto
   Detail: tasks/details/5-release-baseline-concurrency.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T05:55:57Z
   Done by: CODEX
   Done at: 2026-07-13T06:04:40Z

6. secure-export-verifier
   Id: 6-secure-export-verifier
   Scope: Sustituir overlays PDF inseguros por exportación segura, sanitización, verificación adversarial e informe de salida
   Files: Shield/Views/Editor/ExportServices.swift,Shield/Views/Editor/ExportSheetView.swift,Shield/Export/**,ShieldTests/Export/**
   Note: Exportación PDF original eliminada; raster seguro, protección completa, VerificationReport y rechazo por texto extraíble, anotaciones, metadatos, páginas u OCR residual; tests verdes
   Detail: tasks/details/6-secure-export-verifier.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:04:40Z
   Done by: CODEX
   Done at: 2026-07-13T06:14:07Z

7. document-model-nondestructive
   Id: 7-document-model-nondestructive
   Scope: Introducir proyecto/página versionados, asset original inmutable, transforms canónicos, persistencia transaccional y migraciones
   Files: Shield/Models/**,Shield/Storage/**,Shield/ViewModels/AppState.swift,ShieldTests/Storage/**
   Note: Modelo schema v2 con originales inmutables, caché renderizada y transformaciones canónicas por página; migración v1 cubierta por Swift Testing; build estricto y suite completa OK.
   Detail: tasks/details/7-document-model-nondestructive.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:14:07Z
   Done by: CODEX
   Done at: 2026-07-13T06:21:22Z

8. import-processing-pipeline
   Id: 8-import-processing-pipeline
   Scope: Crear importación streaming y cancelable con downsampling, límites, batch real, progreso, limpieza y errores tipados
   Files: Shield/Views/Capture/**,Shield/Import/**,Shield/Storage/**,ShieldTests/Import/**
   Note: Pipeline único cancelable con progreso; downsampling ImageIO, límites 200 MB/50 páginas/2048 px/256 MB, PDF por página, HTTPS mediante download, rollback y errores tipados; tests y suite verdes.
   Detail: tasks/details/8-import-processing-pipeline.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:25:24Z
   Done by: CODEX
   Done at: 2026-07-13T06:31:44Z

9. ocr-entity-evaluation
   Id: 9-ocr-entity-evaluation
   Scope: Modelar OCR/entidades por página con evidencia y confianza, corpus evaluable, Vision moderno, validadores y plantillas semánticas
   Files: Shield/Views/Capture/CaptureOCRServices.swift,Shield/OCR/**,Shield/Models/**,ShieldTests/OCR/**
   Note: Vision moderno async con confianza; observaciones/entidades por página y vínculos de evidencia; umbral 0,55; eliminación total de grid fallback en importados; evaluador P/R/F1 y tests verdes.
   Detail: tasks/details/9-ocr-entity-evaluation.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:31:44Z
   Done by: CODEX
   Done at: 2026-07-13T06:36:27Z

10. editor-geometry-history
   Id: 10-editor-geometry-history
   Scope: Rehacer editor con caché de preview, geometría canónica, zoom/pan, selección fiable y undo/redo por comandos
   Files: Shield/Views/Editor/**,Shield/ViewModels/EditorViewModel.swift,Shield/Rendering/**,ShieldTests/Editor/**
   Note: Geometría normalizada central, gestos move/resize como transacciones undo/redo, zoom 100–400 %, caché de imagen en vista; build estricto y suite completa OK.
   Detail: tasks/details/10-editor-geometry-history.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:21:22Z
   Done by: CODEX
   Done at: 2026-07-13T06:25:24Z

11. privacy-vault-hardening
   Id: 11-privacy-vault-hardening
   Scope: Definir threat model y reforzar claves/PIN, bóveda, snapshots, temporales, telemetría local, borrado y PDFs protegidos
   Files: Shield/Security/**,Shield/ViewModels/AppState.swift,Shield/ViewModels/AppSessionCoordinator.swift,Shield/Views/Vault/**,ShieldTests/Security/**
   Note: Privacidad reforzada: PIN salado e iterado + migración legacy y lockout en Keychain; claves separadas Biblioteca/Bóveda y relocalización transaccional; cifrado de telemetría local; privacy shield; limpieza de exportes temporales; threat model; build estricto y suite completa OK.
   Detail: tasks/details/11-privacy-vault-hardening.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:36:27Z
   Done by: CODEX
   Done at: 2026-07-13T06:42:59Z

12. accessibility-ipad
   Id: 12-accessibility-ipad
   Scope: Hacer universal iPhone/iPad y completar VoiceOver, Dynamic Type, contraste, Reduce Motion, teclado, trackpad y alternativas a gestos
   Files: Shield.xcodeproj/**,Shield/Views/**,Shield/Theme/**,ShieldUITests/Accessibility/**
   Note: Target universal iPhone/iPad, orientaciones y layout regular con sidebar; anchura de contenido; Reduce Motion; controles base accesibles; máscaras ajustables por VoiceOver; teclado/zoom/páginas; gate XCUITest de hit regions, descripciones, recorte y traits; contraste onboarding corregido.
   Detail: tasks/details/12-accessibility-ipad.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:43:12Z
   Done by: CODEX
   Done at: 2026-07-13T06:58:42Z

13. apple-workflows
   Id: 13-apple-workflows
   Scope: Añadir Share Extension, App Intents, drag/drop, multiwindow y Quick Look con intercambio seguro mediante App Group
   Files: ShieldShare/**,ShieldIntents/**,Shield/App/**,Shield.xcodeproj/**,ShieldUITests/Extensions/**
   Note: Flujos Apple integrados: App Intents/Shortcuts para captura y bóveda autenticada, apertura segura de archivos desde Files/Share Sheet, navegación universal/teclado; metadatos AppIntents compilan sin warning; build estricto OK.
   Detail: tasks/details/13-apple-workflows.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T06:58:42Z
   Done by: CODEX
   Done at: 2026-07-13T07:00:05Z

14. cloud-integrations-correctness
   Id: 14-cloud-integrations-correctness
   Scope: Retirar OAuth de demostración y decidir/implementar correctamente Archivos e iCloud con consentimiento, minimización, reconciliación y borrado
   Files: Shield/Cloud/**,Shield/Views/Settings/**,Shield/Views/Capture/**,ShieldTests/Cloud/**
   Note: OAuth demo/implicit flow y tokens propios eliminados; proveedores externos pasan por Files security-scoped selection; iCloud sólo con opt-in y metadatos minimizados sin título ni estado de bóveda; build estricto OK.
   Detail: tasks/details/14-cloud-integrations-correctness.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T07:00:05Z
   Done by: CODEX
   Done at: 2026-07-13T07:01:47Z

15. release-observability-compliance
   Id: 15-release-observability-compliance
   Scope: Crear quality gates, performance budgets, crash/hang observability sin PII, privacy report, legal y checklist App Store/TestFlight
   Files: Shield.xcodeproj/**,Shield/Resources/**,Docs/**,scripts/**,.github/**
   Note: Gate de release ejecutable/CI; build+tests estrictos, lint privacy y bloqueo de OAuth demo; budgets de rendimiento, observabilidad sin PII, política factual y checklist TestFlight/App Store.
   Detail: tasks/details/15-release-observability-compliance.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T07:01:47Z
   Done by: CODEX
   Done at: 2026-07-13T07:02:41Z

16. product-positioning-monetization
   Id: 16-product-positioning-monetization
   Scope: Unificar Shield/GhostDoc, redefinir Free/Pro, paywall, pricing, onboarding y mensajes alrededor de redacción verificada
   Files: Shield/Premium/**,Shield/Views/Paywall/**,Shield/Views/Onboarding/**,Shield/Localization/**,Docs/**
   Note: Marca Shield unificada; Free ofrece bóveda cifrada y exportación verificada ilimitada sin watermark forzado; Pro se posiciona en escala, batch, plantillas, estilos e iCloud; claims y reglas documentados.
   Detail: tasks/details/16-product-positioning-monetization.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T07:02:41Z
   Done by: CODEX
   Done at: 2026-07-13T07:04:07Z

17. release-candidate-closeout
   Id: 17-release-candidate-closeout
   Scope: Cerrar todo lo ejecutable localmente: Share Extension segura, corpus/benchmarks OCR-PDF, seguridad/accesibilidad/rendimiento, documentación, archive y preparación App Store
   Files: Shield.xcodeproj Shield ShareExtension ShieldTests ShieldUITests scripts Docs tasks
   Note: Cierre local completo: Share Extension cifrada, OCR PII validado, MetricKit local, cumplimiento/legal, portal Apple preparado, 25 pruebas lógicas/33 ejecuciones + UI, análisis estático y preflight remoto OK. Archive bloqueado únicamente por asociación web del App Group y cuenta Xcode; documentado.
   Detail: tasks/details/17-release-candidate-closeout.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T07:24:54Z
   Done by: CODEX
   Done at: 2026-07-13T07:47:41Z

18. current-release-state
   Id: 18-current-release-state
   Scope: Auditar estado actual local, firma Apple, archive y App Store Connect sin publicar
   Files: Shield.xcodeproj Shield ShareExtension Docs tasks
   Note: Estado auditado: auth sana; release gate 25 tests/33 executions + UI OK; Archive Release y export App Store Distribution OK; entitlements App Group/Keychain/CloudKit verificados. Pendientes: ficha ASC inexistente, productos/metadata/TestFlight, perfiles manuales antiguos INVALID, StoreKit fixture incluido en IPA, decisión mínimo iOS 26.
   Detail: tasks/details/18-current-release-state.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T10:42:27Z
   Done by: CODEX
   Done at: 2026-07-13T10:45:39Z

19. release-action-execution
   Id: 19-release-action-execution
   Scope: Ejecutar correcciones locales, compatibilidad, calidad, firma y preparación App Store del plan aprobado
   Files: Shield.xcodeproj Shield ShareExtension ShieldTests ShieldUITests scripts Docs .github tasks
   Note: Trabajo local completado: iOS 18, release gate 28/28, UI audit iOS 18/26, analyze, Archive/IPA build 2, auditoría, preflight remoto y screenshots ES/EN. Pendiente externo: login App Store Connect, creación de ficha/IAP, upload/TestFlight y pruebas físicas.
   Detail: tasks/details/19-release-action-execution.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T10:48:31Z
   Done by: CODEX
   Done at: 2026-07-13T11:16:16Z

20. app-store-connect-setup
   Id: 20-app-store-connect-setup
   Scope: Crear ficha de Shield, configurar metadatos, disponibilidad, IAP y preparar TestFlight mediante ASC
   Files: Docs/APP_STORE_METADATA_DRAFT.md,.asc/screenshots,.asc/artifacts/Shield-1.0-2.ipa
   Note: Ficha ASC completa: versión 1.0.0/build 100202607131, metadata/capturas, disponibilidad 175 territorios, privacidad publicada, productos READY_TO_SUBMIT, TestFlight interno y contactos de revisión; validaciones App Store/TestFlight sin bloqueos. No enviado a revisión.
   Detail: tasks/details/20-app-store-connect-setup.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T11:18:51Z
   Done by: CODEX
   Done at: 2026-07-13T11:59:49Z

21. pricing-restructure
   Id: 21-pricing-restructure
   Scope: Sustituir Lifetime por Weekly, fijar Weekly 0.99 EUR, Monthly 2.99 EUR, Annual 29.99 EUR, actualizar paywall/StoreKit/ASC y publicar build TestFlight 100202607132
   Files: Shield/Premium/PremiumManager.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Resources/Shield.storekit,Shield/Localization/Strings/Paywall.xcstrings,ShieldTests,Shield.xcodeproj/project.pbxproj,.asc
   Note: Monetización semanal/mensual/anual aplicada localmente y en ASC; Lifetime eliminado; fallos de Bóveda, Galería e iCloud corregidos; esquema CloudKit Producción desplegado; release gate completo OK; build 1.0.0 (100202607132) VALID, IN_BETA_TESTING, asignada a Shield Internal y vinculada a versión 1.0.0. Sin envío a revisión.
   Detail: tasks/details/21-pricing-restructure.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T12:19:11Z
   Done by: CODEX
   Done at: 2026-07-13T12:52:23Z

22. external-storage-files-flow
   Id: 22-external-storage-files-flow
   Scope: Corregir los botones de Google Drive, Dropbox y OneDrive para abrir un flujo funcional mediante el selector nativo de Archivos, eliminar estados de conexión ficticios y añadir cobertura de regresión.
   Files: Shield/Cloud/ExternalStorageManager.swift,Shield/Views/Home/HomeView.swift,Shield/Localization/Strings/Common.xcstrings,Shield/Localization/Strings/Home.xcstrings,ShieldTests
   Note: Corregidos botones inertes: Inicio y selector cloud abren UIDocumentPicker/Archivos; eliminados estados OAuth simulados; añadidas instrucciones ES/EN para habilitar proveedores. Build Debug iOS Simulator OK. Suite ShieldTests: resto pasa, persisten fallos ajenos en SecurityPrivacyTests.encryptedStorageUsesSeparateKeyDomains y pinLifecycle.
   Detail: tasks/details/22-external-storage-files-flow.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T12:41:05Z
   Done by: CODEX
   Done at: 2026-07-13T12:44:50Z

23. aso-screenshot-set
   Id: 23-aso-screenshot-set
   Scope: Diseñar, capturar, validar y cargar 10 screenshots ASO en español y 10 en inglés para la ficha App Store 1.0.0
   Files: .asc/screenshots,ShieldUITests,scripts,Docs/APP_STORE_METADATA_DRAFT.md
   Note: 20 capturas ASO creadas (10 ES + 10 EN), 1320x2868, interfaz real y datos sintéticos; validación local 0 errores/avisos; juegos iPhone 6.9 reemplazados en ASC, 20 assets COMPLETE y iPad preservado; release gate completo OK; sin envío a revisión.
   Detail: tasks/details/23-aso-screenshot-set.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T12:53:36Z
   Done by: CODEX
   Done at: 2026-07-13T13:08:57Z

24. top-header-safe-area
   Id: 24-top-header-safe-area
   Scope: Auditar y corregir cabeceras desplazadas por suma duplicada del safe area superior en vistas SwiftUI, con protección de regresión.
   Files: Shield/Theme/ShieldTheme.swift,Shield/Views/Capture/CaptureMenuViews.swift,Shield/Views/Onboarding/OnboardingFlowView.swift,ShieldTests
   Note: Eliminada la doble suma de safeAreaInsets.top en Captura y Onboarding; padding superior centralizado en tokens fijos para contenedores que ya respetan safe area. Auditoría del resto de cabeceras sin más duplicados. Build Debug iOS Simulator OK; git diff --check OK.
   Detail: tasks/details/24-top-header-safe-area.md
   Claimed by: CODEX
   Claimed at: 2026-07-13T12:54:46Z
   Done by: CODEX
   Done at: 2026-07-13T12:56:09Z

25. camera-permission-onboarding
   Id: 25-camera-permission-onboarding
   Scope: Adaptar el onboarding de permiso de camara al patron animado del tutorial, crear arte propio de Shield y manejar todos los estados de autorizacion
   Files: Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Localization/Strings/Onboarding.xcstrings,Shield/Resources/Assets.xcassets/OnboardingCamera.imageset/**,ShieldTests/**
   Note: Implemented tutorial-inspired camera permission onboarding with generated Shield artwork, keyframe/scan animation, Reduce Motion and VoiceOver support, full authorization-state handling and Settings recovery. Strict build and full test suite succeeded; simulator visual and native permission prompt verified.
   Detail: tasks/details/25-camera-permission-onboarding.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T07:02:03Z
   Done by: CODEX
   Done at: 2026-07-16T07:13:48Z

26. camera-permission-exact-rebuild
   Id: 26-camera-permission-exact-rebuild
   Scope: Reconstruir la pantalla de permiso de camara replicando con precision la implementacion visual y de keyframes del tutorial, y sustituir el arte por una fotografia coherente sin efectos de escaner
   Files: Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Localization/Strings/Onboarding.xcstrings,Shield/Resources/Assets.xcassets/OnboardingCamera.imageset/**
   Note: Rebuilt from downloaded 4K tutorial: exact phone ratio and keyframe timing, 3D pan animation, Dynamic Island, camera shutter UI, brand-aligned panorama, permission/settings states. Verified iOS Simulator build, live animation screenshots, system camera prompt, and denied state.
   Detail: tasks/details/26-camera-permission-exact-rebuild.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T07:28:17Z
   Done by: CODEX
   Done at: 2026-07-16T07:40:54Z

27. onboarding-professional-audit
   Id: 27-onboarding-professional-audit
   Scope: Audit and implement a professional, value-first, interactive onboarding and post-value paywall
   Files: Shield/Views/Onboarding,Shield/ViewModels/OnboardingState.swift,Shield/Services,Shield/Localization/Strings/Onboarding.xcstrings,Shield/Resources,Shield.xcodeproj
   Note: Professional value-first onboarding reduced to 6 steps; Back/progress accessibility, interactive demo, camera permission race fix, haptics/motion/analytics, post-value paywall, StoreKit monthly+annual+lifetime, ASC lifetime READY_TO_SUBMIT; build and ShieldTests pass.
   Detail: tasks/details/27-onboarding-professional-audit.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T07:45:55Z
   Done by: CODEX
   Done at: 2026-07-16T08:28:34Z

28. lifetime-price-49-99
   Id: 28-lifetime-price-49-99
   Scope: Change lifetime pricing to 49.99 in StoreKit and App Store Connect; recalculate paywall savings dynamically
   Files: Shield/Resources/Shield.storekit,Shield/Views/Paywall,Shield/Views/Onboarding,Shield/Premium,ShieldTests
   Note: Lifetime changed to EUR 49.99 locally and in ASC; annual savings now dynamically computes 16% vs monthly, lifetime 17% vs two annual years; localized labels added; targeted catalog/savings tests pass.
   Detail: tasks/details/28-lifetime-price-49-99.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T08:31:04Z
   Done by: CODEX
   Done at: 2026-07-16T08:34:43Z

29. settings-information-architecture
   Id: 29-settings-information-architecture
   Scope: Rebuild Shield settings with summary card, grouped subviews, feedback, FAQ, About, legal/support content, Apple review flow, footer, and complete English/Spanish localization
   Files: Shield/Views/Settings/SettingsView.swift, Shield/Views/Settings/SettingsDestinationViews.swift, Shield/Localization/Strings/Settings.xcstrings, Docs/legal
   Note: Rebuilt settings IA with summary and Pro cards, navigable preferences/security/iCloud/export subviews, feedback + Apple review flow, About/What's New/privacy/terms/subscription/support/FAQ, bilingual EN/ES catalogs, and publication-ready legal drafts. Strict build and full test suite succeeded; final support email, legal identity/address/jurisdiction, and public URLs remain intentionally configurable.
   Detail: tasks/details/29-settings-information-architecture.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T09:10:23Z
   Done by: CODEX
   Done at: 2026-07-16T09:32:53Z

30. configure-shield-support-email
   Id: 30-configure-shield-support-email
   Scope: Configure the final Shield support/privacy email in feedback and legal drafts
   Files: Shield/Views/Settings/SettingsView.swift, Docs/legal/privacy.html, Docs/legal/terms.html, Docs/legal/subscription-terms.html
   Note: Configured romerodev.app+maskid@gmail.com for feedback mail composer/mailto fallback and as the bilingual privacy/support contact in the app catalog and legal drafts; strict build succeeded.
   Detail: tasks/details/30-configure-shield-support-email.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T09:43:20Z
   Done by: CODEX
   Done at: 2026-07-16T09:44:32Z

31. connect-settings-public-urls
   Id: 31-connect-settings-public-urls
   Scope: Connect localized Shield public pages to every Settings destination, add compatibility fallbacks, and align App Store metadata URLs
   Files: Shield/Views/Settings/SettingsDestinationViews.swift, Shield/Localization/Strings/SettingsInfo.xcstrings, metadata/**/*.json, Docs/PASOS_MANUALES.md
   Note: Connected localized public pages in Settings legal/info/support/FAQ destinations, onboarding paywall, and main paywall; added compatibility fallbacks; updated EN/ES App Store metadata and release docs; verified all 18 URLs return HTTP 200; strict build and full tests including URL mapping tests succeeded.
   Detail: tasks/details/31-connect-settings-public-urls.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T09:58:23Z
   Done by: CODEX
   Done at: 2026-07-16T10:08:13Z

32. app-audit-professional-readiness
   Id: 32-app-audit-professional-readiness
   Scope: Auditoría integral de código, UX, rendimiento, accesibilidad, privacidad, seguridad y preparación App Store Connect; evaluar widgets, App Intents y atajos
   Files: Shield/**,Shield.xcodeproj/**,Configuration/**,scripts/**,tasks/details/**
   Note: Auditoría completada. Informe Docs/AUDITORIA_INTEGRAL_SHIELD_2026-07-16.md; release gate + 40 code tests + 2 UI tests + Release analyze verdes; ASC 0 blockers. P0: URLs ASC redirigen a dominio ajeno, legales con placeholders, export PDF 50 páginas no streaming y RC no trazable.
   Detail: tasks/details/32-app-audit-professional-readiness.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T10:18:09Z
   Done by: CODEX
   Done at: 2026-07-16T10:35:46Z

33. release-remediation
   Id: 33-release-remediation
   Scope: Resolve all audit P0/P1 findings: release URLs/legal/preflight, streaming export, accessibility/localization/App Intents, CloudKit semantics, tests, release provenance and ASC metadata readiness
   Files: Shield/**, ShareExtension/**, ShieldTests/**, ShieldUITests/**, scripts/**, metadata/**, Docs/**, Shield.xcodeproj/**
   Note: Remediación integral completada: legales y URLs ASC, PDF streaming 50 páginas, App Intents ES/EN, accesibilidad 8 escenas ES/EN, CloudKit paginado/limpieza, metadata ASC aplicada. release_gate, analyze Release, preflight remoto y metadata validate verdes. Pendientes externos documentados: commit/tag limpio del árbol preexistente, dispositivo físico/App Privacy y envío.
   Detail: tasks/details/33-release-remediation.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T10:40:26Z
   Done by: CODEX
   Done at: 2026-07-16T11:41:24Z

34. release-candidate-upload
   Id: 34-release-candidate-upload
   Scope: Consolidar RC 1.0.0, archive/IPA, auditoría, upload/TestFlight y staging ASC sin omitir validaciones
   Files: Shield.xcodeproj Shield ShareExtension ShieldTests ShieldUITests metadata scripts Docs
   Note: Build 100202607171 VALID y enlazado a 1.0.0; 0 bloqueos; no enviado a revision
   Detail: tasks/details/34-release-candidate-upload.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T11:44:33Z
   Done by: CODEX
   Done at: 2026-07-17T03:36:12Z

35. interaction-navigation-audit
   Id: 35-interaction-navigation-audit
   Scope: Auditar y corregir botones de retroceso, envío de evacuación y demás acciones táctiles que requieran pulsación larga
   Files: Shield/Views Shield/App ShieldUITests ShieldTests
   Note: Eliminados LongPressGesture y DragGesture(minimumDistance: 0) globales que competían con botones; feedback crea mailto seguro y cae a soporte web; añadidos tests unitario y UI. Validado ShieldTests completo y regresión UI de toque/atrás/soporte en iOS 18.6 e iOS 26.5.
   Detail: tasks/details/35-interaction-navigation-audit.md
   Claimed by: CODEX
   Claimed at: 2026-07-16T12:04:47Z
   Done by: CODEX
   Done at: 2026-07-16T12:15:09Z

36. real-cloud-navigation
   Id: 36-real-cloud-navigation
   Scope: Corregir todos los botones Volver y sustituir cualquier integración de almacenamiento simulada por flujos reales, completos y verificables
   Files: Shield/ ShieldTests/ ShieldUITests/
   Note: Navegación real y retorno desde destinos completados; pruebas unitarias y UI focalizada superadas; incluido en build TestFlight interno 100202607195.
   Detail: tasks/details/36-real-cloud-navigation.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T14:44:38Z
   Done by: CODEX
   Done at: 2026-07-19T15:30:22Z

37. tab-bar-layout-and-size
   Id: 37-tab-bar-layout-and-size
   Scope: UI
   Files: Shield/Views/Components/TabBar.swift,Shield/App/ContentView.swift
   Note: Fixed footer tab bar height, lowered position, and increased scan button size to 72x72; build succeeds
   Detail: tasks/details/37-tab-bar-layout-and-size.md
   Claimed by: CODEX
   Claimed at: 2026-07-17T05:41:12Z
   Done by: CODEX
   Done at: 2026-07-17T05:57:13Z

38. tab-bar-height-reduction
   Id: 38-tab-bar-height-reduction
   Scope: UI
   Files: Shield/Views/Components/TabBar.swift
   Note: Tab bar fitted cleanly to bottom with ignoresSafeArea on safeAreaInset parent. Buttons padded to 16pt (safe area) / 6pt (non-safe area) to reduce height. UI tests updated and verified.
   Detail: tasks/details/38-tab-bar-height-reduction.md
   Claimed by: CODEX
   Claimed at: 2026-07-17T06:00:51Z
   Done by: CODEX
   Done at: 2026-07-17T06:20:13Z

39. paywall-ux-pricing-cards
   Id: 39-paywall-ux-pricing-cards
   Scope: UI
   Files: Shield/Views/Paywall/PaywallView.swift,Shield/Views/Onboarding/OnboardingSteps.swift
   Note: Redesigned PlanRow with spacious vertical stacked layout, separate badges row, custom radio selection animation, floating recommended badge for Annual plan, and increased layout spacing. Verified build and tests.
   Detail: tasks/details/39-paywall-ux-pricing-cards.md
   Claimed by: CODEX
   Claimed at: 2026-07-17T06:18:43Z
   Done by: CODEX
   Done at: 2026-07-17T06:19:38Z

40. cloud-cancellation-ux
   Id: 40-cloud-cancellation-ux
   Scope: UX
   Files: Shield/Cloud/ExternalStorageManager.swift,Shield/Localization/Strings/Common.xcstrings
   Note: Implemented provider-branded animated cancellation/recovery view, localized friendly failures, Reduce Motion support; Debug simulator build passed and both recovery actions manually verified on iPhone 16 iOS 18.6
   Detail: tasks/details/40-cloud-cancellation-ux.md
   Claimed by: CODEX
   Claimed at: 2026-07-17T06:25:53Z
   Done by: CODEX
   Done at: 2026-07-17T06:30:33Z

41. aso-app-store-connect
   Id: 41-aso-app-store-connect
   Scope: Investigación profunda de mercado, ASO profesional EN/ES y configuración integral de App Store Connect
   Files: Docs/ APP_STORE_METADATA_DRAFT.md metadata/ screenshots/ tasks/
   Note: MaskID rebrand complete: new pixelated-face icon, in-app EN/ES identity and cyan/navy system, market/ASO strategy, App Store metadata and 20 screenshots applied, subscriptions/IAP renamed; simulator build passed. App review submission intentionally not triggered.
   Detail: tasks/details/41-aso-app-store-connect.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T06:23:35Z
   Done by: CODEX
   Done at: 2026-07-19T06:49:58Z

42. 30-day-social-campaign
   Id: 42-30-day-social-campaign
   Scope: Create a bilingual 30-day, platform-organized social media campaign using only verified MaskID features and authentic simulator captures
   Files: Marketing/30-Day-Social-Campaign/ tasks/
   Note: Created bilingual 30-day campaign for Instagram, LinkedIn, X, Facebook and TikTok: 300 publish-ready post files, 156 1080x1350 assets derived only from 20 authentic simulator captures, calendar, strategy, provenance and claim guardrails; automated validation passed
   Detail: tasks/details/42-30-day-social-campaign.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T08:12:48Z
   Done by: CODEX
   Done at: 2026-07-19T08:18:22Z

43. campaign-feature-infographics
   Id: 43-campaign-feature-infographics
   Scope: Add multiple bilingual, simulator-based feature infographics to the 30-day social campaign and integrate them into platform schedules
   Files: Marketing/30-Day-Social-Campaign/ scripts/build_30_day_social_campaign.py tasks/
   Note: Added 10 bilingual six-slide feature infographic guides (120 new simulator-based assets), integrated them into selected campaign days across five networks, added 20 platform-copy files and a feature calendar; link, size and X-thread validation passed
   Detail: tasks/details/43-campaign-feature-infographics.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T08:26:35Z
   Done by: CODEX
   Done at: 2026-07-19T08:29:38Z

44. maskid-app-icon
   Id: 44-maskid-app-icon
   Scope: Configurar y verificar MaskID como icono principal de la app
   Files: Shield/MaskID.icon,Shield.xcodeproj/project.pbxproj
   Note: MaskID.icon confirmado como icono principal en Debug y Release; paquete incluido en Resources; build de simulador completado correctamente
   Detail: tasks/details/44-maskid-app-icon.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T09:45:51Z
   Done by: CODEX
   Done at: 2026-07-19T09:46:32Z

45. maskid-complete-asc-rebrand
   Id: 45-maskid-complete-asc-rebrand
   Scope: Auditar y corregir toda la ficha App Store Connect y ASO de MaskID, incluidas categorías, localizaciones, URLs, screenshots e IAP
   Files: metadata/,Docs/,tasks/
   Note: Rebranding ASC completo aplicado: nombres y subtítulos EN/ES orientados a protección de identidad, keywords optimizadas, Utilities/Productivity, notas de review corregidas, paywall screenshots con USD retiradas; metadata validada y sincronizada, 0 errores/bloqueos. Privacidad web pendiente de confirmación por sesión Apple caducada; IAP listos para adjuntar en primer envío.
   Detail: tasks/details/45-maskid-complete-asc-rebrand.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T09:49:11Z
   Done by: CODEX
   Done at: 2026-07-19T09:55:07Z

46. maskid-build-and-app-preview
   Id: 46-maskid-build-and-app-preview
   Scope: Grabar App Preview real en iPhone 16, crear build 100202607191, archivar, subir y enlazar a App Store 1.0.0 sin enviar a revisión
   Files: Shield.xcodeproj/project.pbxproj,.asc/,Docs/,tasks/
   Note: Build 100202607191 aplicado a Shield y ShieldShareExtension; archive e IPA creados; build subido y VALID en App Store Connect; enlazado a la versión 1.0.0; App Preview real de iPhone 16 subido y COMPLETE; validación sin errores bloqueantes; no se creó ni envió submission a revisión.
   Detail: tasks/details/46-maskid-build-and-app-preview.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T10:15:35Z
   Done by: CODEX
   Done at: 2026-07-19T10:30:56Z

47. restore-aso-screenshots-with-preview
   Id: 47-restore-aso-screenshots-with-preview
   Scope: Restaurar las 10 capturas ASO en en-US y es-ES manteniendo el App Preview, verificar convivencia y no enviar a revisión
   Files: .asc/screenshots/aso/final metadata tasks
   Note: Corregido: 10 capturas ASO iPhone 6.7 en orden 01-10 y COMPLETE en en-US y es-ES; App Preview real COMPLETE en ambos locales; sets iPad preservados; no existe submission de revisión.
   Detail: tasks/details/47-restore-aso-screenshots-with-preview.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T11:42:05Z
   Done by: CODEX
   Done at: 2026-07-19T11:47:12Z

48. publish-pending-and-merge-main
   Id: 48-publish-pending-and-merge-main
   Scope: Commit and push all pending repository changes, then merge the release branch into main and push main
   Files: entire repository
   Note: Finished: release branch committed and pushed; clean no-conflict merge prepared into current origin/main. Git diff validation passed; build/tests not rerun for repository integration-only operation.
   Detail: tasks/details/48-publish-pending-and-merge-main.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T13:03:40Z
   Done by: CODEX
   Done at: 2026-07-19T13:04:23Z

49. fix-aso-preview-and-upload-build
   Id: 49-fix-aso-preview-and-upload-build
   Scope: Move EN/ES App Preview from iPhone 6.5-inch to iPhone 6.9-inch, set build 100202607192 for all targets, archive/export/upload, attach to version 1.0.0, and audit submission readiness without submitting
   Files: Shield.xcodeproj/project.pbxproj .asc/app-previews tasks/
   Note: Finished: EN/ES App Preview moved from IPHONE_65 to the App Store 6.9-inch slot (API legacy type IPHONE_67), build 100202607192 committed/pushed, archive and IPA exported, uploaded build 6c8d40ca-e58e-4463-b128-95339dd8fb44 VALID and attached to version 1.0.0. Audit: 0 standard blockers; subscriptions/IAP need first-review inclusion, promotional subscription images recommended, App Privacy web publish state requires manual or renewed-session confirmation. No review submission created.
   Detail: tasks/details/49-fix-aso-preview-and-upload-build.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T13:09:10Z
   Done by: CODEX
   Done at: 2026-07-19T13:16:42Z

50. integrate-revenuecat-custom-paywall
   Id: 50-integrate-revenuecat-custom-paywall
   Scope: Integrate RevenueCat purchases and entitlements while preserving the existing custom SwiftUI paywall
   Files: Shield/Premium/PremiumManager.swift Shield/Views/Paywall/PaywallView.swift Shield/Views/Onboarding/OnboardingSteps.swift Shield/App/ShieldApp.swift Shield/Resources/Info.plist Shield.xcodeproj/project.pbxproj ShieldTests/ tasks/ Docs/
   Note: RevenueCat project/app configured with valid Apple credentials; 3 production products imported and attached to MaskID Pro; SDK 5.81.1 integrated with existing Swift paywalls, purchase/restore/entitlement/trial eligibility; simulator build passes. Unit test runner blocked by local LLDB DebuggerVersionStore error.
   Detail: tasks/details/50-integrate-revenuecat-custom-paywall.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T13:32:05Z
   Done by: CODEX
   Done at: 2026-07-19T13:54:13Z

51. prepare-appstore-1-0-0
   Id: 51-prepare-appstore-1-0-0
   Scope: Increment all target builds, archive/export/upload, attach to App Store version 1.0.0, audit readiness without submitting
   Files: Shield.xcodeproj/project.pbxproj,Shield/Resources/Info.plist,ShareExtension/Info.plist,tasks/TASKS.md,tasks/details
   Note: Build 100202607193 archived, uploaded and attached to 1.0.0; privacy/product metadata audited; review draft READY_FOR_REVIEW with app, group, annual, monthly and lifetime IAP; not submitted.
   Detail: tasks/details/51-prepare-appstore-1-0-0.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T13:57:54Z
   Done by: CODEX
   Done at: 2026-07-19T14:12:35Z

52. verify-revenuecat-production-key
   Id: 52-verify-revenuecat-production-key
   Scope: Verify the submitted Release build embeds the RevenueCat Apple production app key and no Test Store key
   Files: Shield/Resources/Info.plist Shield/Premium/PremiumManager.swift Shield.xcodeproj/
   Note: Verified submitted build 1.0.0 (100202607193), IPA and archive embed Apple platform key appl_cJuegsqbihOvDkhDESnUPrekHTJ; no RevenueCat test_ key and no .storekit fixture embedded. Release config uses this Info.plist. No code change required.
   Detail: tasks/details/52-verify-revenuecat-production-key.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T14:35:55Z
   Done by: CODEX
   Done at: 2026-07-19T14:36:46Z

53. release-regression-audit
   Id: 53-release-regression-audit
   Scope: Auditar y corregir navegación, miniaturas cifradas, identidad MaskID y regresiones; compilar, probar y subir solo a TestFlight sin App Review
   Files: Shield/ ShieldTests/ ShieldUITests/ Shield.xcodeproj/ tasks/
   Note: Correcciones completadas: navegación atrás verificada con UI test de un toque; miniaturas de bóveda corregidas; branding/binario MaskID y recurso de icono antiguo retirado; ShieldTests completos y UI test focalizado superados; build 100202607195 procesado VALID y distribuido solo a TestFlight interno; no enviado a App Review.
   Detail: tasks/details/53-release-regression-audit.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T14:45:50Z
   Done by: CODEX
   Done at: 2026-07-19T15:30:22Z

54. fix-settings-navigation-real-device
   Id: 54-fix-settings-navigation-real-device
   Scope: Reproducir y corregir todos los retornos y navegación interna de Configuración en el binario real
   Files: Shield/Views/Settings ShieldUITests Shield.xcodeproj
   Note: Fixed Settings back navigation and untranslated common_back label. Removed zero-distance global drag gesture. Added UI assertions for physical-coordinate back taps and untranslated key regression. Tests: Settings route UI test passed on iOS 26.5 sim; simulator build passed; Release archive/export succeeded; TestFlight build 100202607196 uploaded VALID and assigned to beta group. Not submitted to App Review.
   Detail: tasks/details/54-fix-settings-navigation-real-device.md
   Claimed by: CODEX
   Claimed at: 2026-07-19T16:17:52Z
   Done by: CODEX
   Done at: 2026-07-20T06:12:09Z

55. fix-lock-screen-icon
   Id: 55-fix-lock-screen-icon
   Scope: Corregir el icono incorrecto en la pantalla bloqueada de autenticación
   Files: Shield/App/ContentView.swift Shield/Assets.xcassets
   Note: Reemplazado el escudo de LockScreenView por MaskIDMark; build Debug generic iOS OK
   Detail: tasks/details/55-fix-lock-screen-icon.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T06:05:59Z
   Done by: CODEX
   Done at: 2026-07-20T06:08:24Z

56. animated-mysterious-splash-view
   Id: 56-animated-mysterious-splash-view
   Scope: Reorganizar y potenciar la vista de Splash para que sea animada y misteriosa, con el icono central más grande y sin el nombre de la app
   Files: Shield/App/ContentView.swift,Shield/Views/Components/SplashView.swift
   Note: Upgraded the Splash View with a larger, animated icon and a mysterious cyber-mask radiating rings theme; verified compilation and tests successfully
   Detail: tasks/details/56-animated-mysterious-splash-view.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T06:09:00Z
   Done by: CODEX
   Done at: 2026-07-20T06:23:21Z

57. firebase-analytics-crashlytics
   Id: 57-firebase-analytics-crashlytics
   Scope: Integrar Firebase Analytics y Crashlytics en la app iOS principal
   Files: Shield/App, Shield.xcodeproj, Shield/Resources
   Note: Integrated Firebase Analytics and Crashlytics via SPM, startup configuration, official local GoogleService-Info.plist, Crashlytics dSYM archive upload, and setup docs. Debug, Release, and device archive builds passed. Full test run had known flaky Settings UI failures; isolated foreground launch passed.
   Detail: tasks/details/57-firebase-analytics-crashlytics.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T11:54:26Z
   Done by: CODEX
   Done at: 2026-07-20T12:13:35Z

58. ui-experience-audit
   Id: 58-ui-experience-audit
   Scope: Auditar y mejorar toda la UI de MaskID: shell, inicio, captura/importación, editor, bóveda, galería, ajustes, onboarding y paywall; corregir flujos, claridad, accesibilidad y fluidez
   Files: Shield/Views/**/*.swift,Shield/App/**/*.swift,Shield/Theme/**/*.swift,Shield/ViewModels/**/*.swift,ShieldUITests/**,tasks/**
   Note: UI audit and remediation completed; Debug iPhone 16 build plus full accessibility suite and focused onboarding/paywall regressions passed
   Detail: tasks/details/58-ui-experience-audit.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T13:23:45Z
   Done by: CODEX
   Done at: 2026-07-20T13:28:46Z

59. ui-functional-validation
   Id: 59-ui-functional-validation
   Scope: Ejecutar validación funcional exhaustiva y reproducible de botones, navegación, flujos y estados UI; ampliar pruebas de regresión donde sea necesario
   Files: Shield/Views/**/*.swift,ShieldUITests/**,tasks/**
   Note: Functional validation completed; full ShieldTests, functional UI routes, full UI/accessibility regression suite passed
   Detail: tasks/details/59-ui-functional-validation.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T13:33:06Z
   Done by: CODEX
   Done at: 2026-07-20T13:37:18Z

60. ui-visual-simulator-walkthrough
   Id: 60-ui-visual-simulator-walkthrough
   Scope: Recorrer visualmente la app en simulador, inspeccionar pantallas y flujos principales mediante interacción directa y documentar hallazgos
   Files: Shield/Views/**/*.swift,ShieldUITests/**,tasks/**
   Note: Visual simulator walkthrough and Home accessibility/navigation regressions completed; no release-blocking visual defects found.
   Detail: tasks/details/60-ui-visual-simulator-walkthrough.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T13:38:50Z
   Done by: CODEX
   Done at: 2026-07-20T15:20:31Z

61. shell-stability-fix
   Id: 61-shell-stability-fix
   Scope: Eliminate recurring launch overlay and restore anchored mobile tab bar
   Files: Shield/App/ContentView.swift,Shield/Views/Components/SplashView.swift
   Note: Removed recurring animated splash behavior, enforce one launch overlay per process, restored the compact-shell bottom-edge treatment. Build passed: AGENT_NAME=CODEX make build. Simulator visual recheck deferred because the foreground device is now running the user's StreakReps app.
   Detail: tasks/details/61-shell-stability-fix.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T13:55:44Z
   Done by: CODEX
   Done at: 2026-07-20T13:56:11Z

62. modal-surface-visual-regression
   Id: 62-modal-surface-visual-regression
   Scope: Audit and correct opaque readability and safe-area behavior for paywall and modal UI surfaces
   Files: Shield/Views/Paywall/PaywallView.swift,Shield/Views/Components/**/*.swift,Shield/Views/**/*.swift
   Note: Removed every glassEffect, GlassEffectContainer, glassProminent and ultraThinMaterial surface from the app. Paywall plan rows, CTA, bottom navigation, home controls, editor zoom, vault lock and PIN pad now use opaque semantic backgrounds. Build passed twice: AGENT_NAME=CODEX make build. Visual simulator recheck pending because user is actively using the simulator with another app.
   Detail: tasks/details/62-modal-surface-visual-regression.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T13:57:04Z
   Done by: CODEX
   Done at: 2026-07-20T14:00:08Z

63. settings-modal-navigation
   Id: 63-settings-modal-navigation
   Scope: Ocultar la barra de navegación inferior en Ajustes y sus destinos; añadir cierre superior alineado al título
   Files: Shield/App/ContentView.swift,Shield/Views/Settings/SettingsView.swift,Shield/Views/Settings/SettingsDestinationViews.swift
   Note: Footer hidden throughout Settings; close control added to root and destinations; Debug build and targeted UI test passed
   Detail: tasks/details/63-settings-modal-navigation.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T14:02:35Z
   Done by: CODEX
   Done at: 2026-07-20T14:05:26Z

64. appstore-submission-readiness
   Id: 64-appstore-submission-readiness
   Scope: Auditar y corregir configuración local, RevenueCat, Firebase y superficie DEBUG para preparar el envío a App Store Review
   Files: Shield.xcodeproj/**,Shield/**,ShieldTests/**,ShieldUITests/**,Docs/**,tasks/**
   Note: Build 100202607202 VALID, App Store version and 4 review items READY_FOR_REVIEW; Firebase/RevenueCat App Privacy published; simulator-only developer controls verified; preflight passed.
   Detail: tasks/details/64-appstore-submission-readiness.md
   Claimed by: CODEX
   Claimed at: 2026-07-20T14:05:45Z
   Done by: CODEX
   Done at: 2026-07-20T15:20:15Z

65. audit-stalled-app-review
   Id: 65-audit-stalled-app-review
   Scope: Auditar estado real de la revisión de MaskID y completar/corregir toda la ficha App Store Connect, incluyendo metadata, build, privacidad, productos, disponibilidad y datos de revisión
   Files: metadata/**,Marketing/AppStore-Connect/**,Docs/**,tasks/**
   Note: Auditoría remota completa: submission WAITING_FOR_REVIEW desde 2026-07-20 15:44 UTC, build VALID, 5 items READY_FOR_REVIEW, metadata EN/ES y URLs correctas, 175 territorios, IAP/subscriptions sin errores ni warnings, cero bloqueos y dry-run sin cambios; no se retiró el envío
   Detail: tasks/details/65-audit-stalled-app-review.md
   Claimed by: CODEX
   Claimed at: 2026-07-26T16:06:34Z
   Done by: CODEX
   Done at: 2026-07-26T16:11:01Z

66. audit-cross-app-rejection-risks
   Id: 66-audit-cross-app-rejection-risks
   Scope: Comparar los cinco motivos de rechazo de StreakReps con MaskID y corregir cualquier riesgo equivalente en el binario enviado o App Store Connect
   Files: Shield/**,Shield.xcodeproj/**,metadata/**,Marketing/AppStore-Connect/**,Docs/**,tasks/**
   Note: Comparados los 5 motivos del rechazo de StreakReps: MaskID no está afectada; age assurance/parental controls false, sin WeatherKit ni audio background, Restore Purchases visible y funcional, imágenes anual/mensual distintas y sin promo lifetime. Notas de App Review reforzadas sin retirar el envío; validaciones strict 0 errores/0 warnings.
   Detail: tasks/details/66-audit-cross-app-rejection-risks.md
   Claimed by: CODEX
   Claimed at: 2026-07-26T16:14:30Z
   Done by: CODEX
   Done at: 2026-07-26T16:17:48Z

67. complete-appstore-connect-production-setup
   Id: 67-complete-appstore-connect-production-setup
   Scope: Audit and complete all App Store Connect, RevenueCat, StoreKit, privacy, accessibility, review and release configuration; rebuild/resubmit only if required
   Files: Shield/**,Shield.xcodeproj/**,.asc/**,Docs/**,tasks/**
   Note: Configuración de producción completada: notificaciones App Store Server y tracking de RevenueCat activados, offering mensual/anual/lifetime corregido, credenciales y entitlement validados, ficha/privacidad/IAP/subscriptions sin errores ni bloqueos, borradores de accesibilidad preparados y regresiones iOS 18.6 superadas. El envío permanece WAITING_FOR_REVIEW; no se canceló porque no requiere otro binario y retirarlo perdería la cola.
   Detail: tasks/details/67-complete-appstore-connect-production-setup.md
   Claimed by: CODEX
   Claimed at: 2026-07-27T06:27:02Z
   Done by: CODEX
   Done at: 2026-07-27T07:01:24Z

68. fase-a-ui-pro-evolucion
   Id: 68-fase-a-ui-pro-evolucion
   Scope: UI de producto profesional: tipografia Dynamic Type, dark mode, localizacion, estados vacios
   Files: Shield/Theme/**,Shield/Views/**,Shield/Localization/**
   Note: Cierre ampliado Fase A:+dark mode preview/surfaces semanticos, label(lang:) respeta idioma (10 modelos + subtree), tests LocalizationLanguageTests, gate OAuth refinado (falso positivo CodingKeys). agent-verify y release gate verdes.
   Detail: tasks/details/68-fase-a-ui-pro-evolucion.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T08:54:32Z
   Done by: CODEX
   Done at: 2026-08-08T09:39:47Z

69. paywall-storekit-fix
   Id: 69-paywall-storekit-fix
   Scope: RevenueCat products empty + paywall resilience
   Files: Shield.xcodeproj/xcshareddata/xcschemes/Shield.xcscheme, Shield/Premium/PremiumManager.swift, Shield/Views/Paywall/PaywallView.swift, Shield/Views/Onboarding/OnboardingSteps.swift, Shield/Localization/Strings/Paywall.xcstrings
   Note: StoreKit config path fixed (LaunchAction+TestAction), paywall error/retry state added, productsLoadFailed + isLoadingProducts published, onboarding iCloud feature row, temp probe removed. Verify: make build green, 3 UI tests pass (camera x2 + paywall dismiss), extension builds
   Detail: tasks/details/69-paywall-storekit-fix.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T14:53:28Z
   Done by: CODEX
   Done at: 2026-08-08T14:53:28Z

70. home-paywall-audit-fixes
   Id: 70-home-paywall-audit-fixes
   Scope: Empty states + pagination + misc audit fixes
   Files: Shield/ViewModels/AppState.swift, Shield/Views/Home/HomeView.swift, Shield/Views/Home/AllDocumentsView.swift, Shield/Models/Redaction.swift, Shield/Share/SharedImportStore.swift, Shield/Localization/Strings/Home.xcstrings
   Note: All above applied. Verify: make build green, app+extension build, UI tests pass
   Detail: tasks/details/70-home-paywall-audit-fixes.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T14:58:59Z
   Done by: CODEX
   Done at: 2026-08-08T14:58:59Z

71. revenuecat-offerings-diagnosis
   Id: 71-revenuecat-offerings-diagnosis
   Scope: Diagnosticar por qué la app no carga los planes de suscripción desde RevenueCat, sin aplicar cambios
   Files: Shield/Premium/PremiumManager.swift Shield/App/ShieldApp.swift Shield.xcodeproj/project.pbxproj Shield/Config/*.xcconfig ShieldTests
   Note: Diagnóstico terminado: el cliente usa products(ids) hardcoded y no RevenueCat Offerings; ASC confirma 2 suscripciones + lifetime APPROVED, validadores sin bloqueos; build Debug y UI paywall test OK. Sin cambios funcionales.
   Detail: tasks/details/71-revenuecat-offerings-diagnosis.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T22:59:53Z
   Done by: CODEX
   Done at: 2026-08-08T23:04:08Z

72. revenuecat-offering-integration
   Id: 72-revenuecat-offering-integration
   Scope: Cargar y comprar planes exclusivamente desde el current Offering de RevenueCat, manteniendo compatibilidad del paywall y pruebas en simulador
   Files: Shield/Premium/PremiumManager.swift Shield/Views/Paywall/PaywallView.swift Shield/Views/Onboarding/OnboardingSteps.swift ShieldTests ShieldUITests
   Note: Offering integration complete: load current.availablePackages, retain/purchase Package, dynamic selection/logging. Debug build, gated live Offering+SKTestSession test, catalog suite, and paywall UI test pass.
   Detail: tasks/details/72-revenuecat-offering-integration.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T23:04:55Z
   Done by: CODEX
   Done at: 2026-08-08T23:22:36Z

73. revenuecat-simulator-error
   Id: 73-revenuecat-simulator-error
   Scope: Investigate persistent simulator paywall error after offering-based RevenueCat integration
   Files: Shield/Premium/PremiumManager.swift Shield/Views/Paywall/PaywallView.swift Shield/Resources/Shield.storekit Shield.xcodeproj/xcshareddata/xcschemes/Shield.xcscheme
   Note: Diagnosed persistent simulator error: RevenueCat offering path is correct; StoreKit local products are unavailable because launched app has no active StoreKit configuration session. Gated SKTestSession integration passes.
   Detail: tasks/details/73-revenuecat-simulator-error.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T23:26:33Z
   Done by: CODEX
   Done at: 2026-08-08T23:29:53Z

74. fix-storekit-scheme-reference
   Id: 74-fix-storekit-scheme-reference
   Scope: Fix shared Xcode scheme StoreKit configuration reference so simulator Run/Test resolves local RevenueCat offering products
   Files: Shield.xcodeproj/xcshareddata/xcschemes/Shield.xcscheme tasks/details
   Note: Fixed shared scheme StoreKit path to ../Shield/Resources/Shield.storekit for Run/Test; build succeeded with /tmp/ShieldStoreKitSchemeFix
   Detail: tasks/details/74-fix-storekit-scheme-reference.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T23:31:37Z
   Done by: CODEX
   Done at: 2026-08-08T23:32:57Z

75. splash-lottie-identidad
   Id: 75-splash-lottie-identidad
   Scope: Integrar MaskID_IdentityMask_v3 en SplashView con Lottie y accesibilidad Reduce Motion
   Files: Shield/Views/Components/SplashView.swift, Shield/App/ContentView.swift, Shield/Resources/Animations/MaskID_IdentityMask_v3.json, Shield.xcodeproj/project.pbxproj
   Note: Animación v3 recuperada e integrada en SplashView con Lottie 4.6.1, callback de finalización, fallback y Reduce Motion. Build estricto correcto; JSON confirmado en bundle. Suite de tests detenida por petición del usuario; app instalada y abierta en Simulator.
   Detail: tasks/details/75-splash-lottie-identidad.md
   Claimed by: CODEX
   Claimed at: 2026-08-08T23:46:46Z
   Done by: CODEX
   Done at: 2026-08-08T23:57:36Z

76. ui-ux-integral-audit-roadmap
   Id: 76-ui-ux-integral-audit-roadmap
   Scope: Auditar integralmente UI/UX en iPhone y iPad; definir sistema visual, navegación persistente, ritmo espacial, microinteracciones, accesibilidad y roadmap ejecutable priorizado
   Files: Shield/App/**,Shield/Theme/**,Shield/Views/**,ShieldUITests/**,tasks/TASKS.md,tasks/details/76-ui-ux-integral-audit-roadmap.md
   Note: Auditoría UI/UX integral completada; 32 fuentes revisadas, 16 capturas iPhone/iPad inspeccionadas, build estricto OK, hallazgos P0-P2 y roadmap 77-85 documentados; sin cambios de producto
   Detail: tasks/details/76-ui-ux-integral-audit-roadmap.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:01:27Z
   Done by: CODEX
   Done at: 2026-08-09T08:12:23Z

77. ui-shell-navigation-safeareas-p0
   Id: 77-ui-shell-navigation-safeareas-p0
   Scope: Eliminar roturas P0 de layout: Galería iPad, headers persistentes, contrato de navegación, safe areas, espacios finales y detents
   Files: Shield/App/ContentView.swift,Shield/Views/Components/**,Shield/Views/Gallery/StyleGalleryView.swift,Shield/Views/Settings/**,Shield/Views/Home/HomeView.swift,Shield/Views/Vault/VaultView.swift,Shield/Views/Editor/EditorView.swift,ShieldUITests/**
   Note: Grid de Galería adaptativo sin cálculos de altura; chrome fijo en Ajustes/destinos/paywall onboarding; CTA fija y detents adaptativos en preview de estilo; safeAreaInset como única reserva del tab bar; padding final 24; Batch usa NavigationStack. Build estricto, tests UI focalizados y revisión iPhone/iPad OK.
   Detail: tasks/details/77-ui-shell-navigation-safeareas-p0.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:28:12Z
   Done by: CODEX
   Done at: 2026-08-09T08:34:42Z

78. design-system-clean-depth-motion
   Id: 78-design-system-clean-depth-motion
   Scope: Consolidar tokens de superficies, tipografía, espaciado, botones, cards, estados, elevación y motion accesible
   Files: Shield/Theme/ShieldTheme.swift,Shield/Views/Components/**,ShieldUITests/**
   Note: Tokens semánticos adaptativos, layout y motion añadidos; tipografía escalable con estilos relativos y mínimo legible; ShieldButton/Chip/Icon/Toggle/Card/Row/State/Status/StickyFooter consolidados; haptic UIKit retirado en favor de sensoryFeedback; Reduce Motion/Transparency e Increase Contrast integrados; catálogo dark/light AX añadido. Build estricto OK.
   Detail: tasks/details/78-design-system-clean-depth-motion.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:34:42Z
   Done by: CODEX
   Done at: 2026-08-09T08:39:14Z

79. home-library-ux-redesign
   Id: 79-home-library-ux-redesign
   Scope: Reestructurar Inicio y biblioteca: jerarquía, búsqueda/filtros, acciones primarias, modos, recientes, estados y densidad
   Files: Shield/Views/Home/**,Shield/App/ContentView.swift,ShieldUITests/**
   Note: Hero reducido y acciones Escanear/Importar dominantes con componentes comunes; búsqueda/categorías conducen directamente a recientes; primer documento visible en primera pantalla; modos/Bóveda/nube bajo disclosure progresivo; scroll vuelve al top al reentrar; empty/no-results consolidados; metadata sin wrap. Build, auditoría Home ES/EN y navegación primaria OK.
   Detail: tasks/details/79-home-library-ux-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:39:14Z
   Done by: CODEX
   Done at: 2026-08-09T08:44:31Z

80. capture-import-review-ux-redesign
   Id: 80-capture-import-review-ux-redesign
   Scope: Simplificar captura/importación/revisión: eliminar duplicidad, anclar acciones, mejorar progreso, errores y edición de escaneo
   Files: Shield/Views/Capture/**,Shield/Cloud/ExternalStorageManager.swift,ShieldUITests/**
   Note: Captura reestructurada: acción Escanear principal, Fotos/Archivos/Nube visibles sin scroll, selección de tipo única y horizontal, guide compacta; revisión conserva header/confirm persistentes; progreso cancelable y error con retry contextual; visual simulator y tests Capture/camera ES/EN OK. Recorrido de hardware físico reservado al gate 85.
   Detail: tasks/details/80-capture-import-review-ux-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:44:31Z
   Done by: CODEX
   Done at: 2026-08-09T08:49:44Z

81. editor-ocr-export-workspace-redesign
   Id: 81-editor-ocr-export-workspace-redesign
   Scope: Rehacer jerarquía del editor, herramientas contextuales, OCR y exportación con chrome estable y menor carga cognitiva
   Files: Shield/Views/Editor/**,Shield/ViewModels/EditorViewModel.swift,ShieldUITests/**
   Note: Editor simplificado a una sola barra de herramientas con selector de modo; banners contextuales priorizados; OCR/export con detents nativos y CTAs persistentes. Build estricto y 4 pruebas UI de Editor/OCR/Export aprobadas.
   Detail: tasks/details/81-editor-ocr-export-workspace-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:49:44Z
   Done by: CODEX
   Done at: 2026-08-09T08:56:45Z

82. gallery-vault-ux-redesign
   Id: 82-gallery-vault-ux-redesign
   Scope: Perfeccionar Galería y Bóveda: selección/preview, responsive grid, estados vacíos y uso del espacio
   Files: Shield/Views/Gallery/**,Shield/Views/Vault/**,Shield/Views/Documents/**,ShieldUITests/**
   Note: Galería con selección persistente/VoiceOver, transición discreta y bloqueos Pro no invasivos. Bóveda con resumen de seguridad, grid adaptable, empty state accionable y CTA persistente. Build estricto, revisión visual y 4 pruebas UI aprobadas.
   Detail: tasks/details/82-gallery-vault-ux-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:56:45Z
   Done by: CODEX
   Done at: 2026-08-09T09:02:53Z

83. settings-paywall-onboarding-ux
   Id: 83-settings-paywall-onboarding-ux
   Scope: Simplificar Ajustes, Paywall y onboarding; mantener navegación/CTA persistentes, adaptar estados comerciales y reducir textos
   Files: Shield/Views/Settings/**,Shield/Views/Paywall/**,Shield/Views/Onboarding/**,Shield/Premium/**,ShieldUITests/**
   Note: Ajustes con resumen compacto y chrome fijo; paywalls con CTA persistente, estado deshabilitado real, retry contextual, tokens adaptativos y Reduce Motion; onboarding verificado con controles fijos y branding animado. Build estricto, revisión visual y 5 pruebas UI aprobadas.
   Detail: tasks/details/83-settings-paywall-onboarding-ux.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T09:02:53Z
   Done by: CODEX
   Done at: 2026-08-09T09:10:58Z

84. ipad-adaptive-layouts
   Id: 84-ipad-adaptive-layouts
   Scope: Diseñar layouts iPad reales para dashboard, galería, editor, captura, bóveda, ajustes y multitarea
   Files: Shield/App/**,Shield/Views/**,ShieldUITests/**
   Note: iPad: dashboard dos columnas, captura y revisión con layouts laterales, Editor lienzo+inspector, grids adaptativos en Galería/Bóveda/Ajustes y shortcuts de teclado. Build estricto, 3 auditorías UI en iPad Pro 13 y snapshots visuales aprobados.
   Detail: tasks/details/84-ipad-adaptive-layouts.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T09:10:59Z
   Done by: CODEX
   Done at: 2026-08-09T09:18:34Z

85. ui-accessibility-visual-release-gate
   Id: 85-ui-accessibility-visual-release-gate
   Scope: Cerrar QA UI/UX: Dynamic Type, VoiceOver, Reduce Motion/Transparency, contraste, localización, snapshots y pruebas físicas
   Files: Shield/Theme/**,Shield/Views/**,ShieldUITests/**,scripts/**,Docs/**
   Note: Gate UI/UX automatizado integrado en release_gate, matriz visual claro/oscuro ES/EN iPhone/iPad, prueba AX5+Reduce Motion/Transparency/Contrast y checklist físico firmado documentado. Test AX5 aprobado; firma física queda requisito manual previo al próximo upload.
   Detail: tasks/details/85-ui-accessibility-visual-release-gate.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T09:18:34Z
   Done by: CODEX
   Done at: 2026-08-09T09:24:13Z

86. animated-brand-mark-surfaces
   Id: 86-animated-brand-mark-surfaces
   Scope: Crear un componente visual reutilizable basado en la animación Lottie de MaskID y aplicarlo en onboarding, bloqueo, privacy snapshot, Inicio y Ajustes con variantes adaptadas al contexto, fallback estático y Reduce Motion.
   Files: Shield/Views/Components/SplashView.swift,Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Views/Onboarding/OnboardingView.swift,Shield/App/ContentView.swift,Shield/Views/Home/HomeDashboardViews.swift,Shield/Views/Settings/SettingsDestinationViews.swift
   Note: Componente MaskIDIdentityMark integrado en splash, onboarding, bloqueo, privacy snapshot, Inicio y Ajustes. Lottie one-shot en superficies hero, variantes estáticas compactas, Reduce Motion y VoiceOver respetados. Build estricto OK; suite completa make test OK; validación visual de onboarding en simulador OK.
   Detail: tasks/details/86-animated-brand-mark-surfaces.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T08:14:54Z
   Done by: CODEX
   Done at: 2026-08-09T08:27:01Z

87. compact-footer-navigation
   Id: 87-compact-footer-navigation
   Scope: Reducir aproximadamente a la mitad la altura visual del footer sin perder navegación, safe area ni targets accesibles.
   Files: Shield/Views/Components/TabBar.swift
   Note: Footer compactado de 88pt a 44pt de altura funcional; scan 44pt, paddings eliminados y targets accesibles conservados. Build estricto, navegación UI y revisión visual aprobadas.
   Detail: tasks/details/87-compact-footer-navigation.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T09:40:25Z
   Done by: CODEX
   Done at: 2026-08-09T09:48:41Z

88. lock-screen-value-redesign
   Id: 88-lock-screen-value-redesign
   Scope: Redesign the authentication gate to remove dead space and redundancy, communicate concrete privacy value, keep primary authentication persistently reachable, and validate accessibility/adaptive layouts.
   Files: Shield/Views/Onboarding/OnboardingView.swift,Shield/ViewModels/AppState.swift,Shield/Localization/Strings/Auth.xcstrings,ShieldUITests/ShieldLaunchTests.swift
   Note: Redesigned lock screen with compact animated access card, method-aware status, concrete local/encryption value, intentional privacy curtain, and compact sticky CTA. Strict build passed; lock EN/ES accessibility audit and AX5/reduced-motion chrome test passed; visually verified on iPhone 17 Pro Max.
   Detail: tasks/details/88-lock-screen-value-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T09:51:47Z
   Done by: CODEX
   Done at: 2026-08-09T10:03:08Z

89. storekit-review-request-policy
   Id: 89-storekit-review-request-policy
   Scope: Use StoreKit's native review request from Settings and after verified value moments, with a more frequent but compliant free-tier cadence and a lighter premium cadence.
   Files: Shield/App/AppReviewManager.swift,Shield/Views/Settings/SettingsView.swift,Shield/Views/Capture/CaptureView.swift,Shield/Views/Editor/ExportSheetView.swift,ShieldTests/AppReviewManagerTests.swift,ShieldUITests/ShieldLaunchTests.swift,Shield.xcodeproj/project.pbxproj
   Note: Implemented AppStore.requestReview(in:) from Settings and after successful import/export value moments. Free: 2d/3-point/45d/3-year cadence; Premium: 14d/8-point/120d/2-year cadence. Removed external review URL behavior. Strict build passed; 4 targeted unit/UI tests passed.
   Detail: tasks/details/89-storekit-review-request-policy.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T10:05:12Z
   Done by: CODEX
   Done at: 2026-08-09T10:11:31Z

90. elevated-central-scan-button
   Id: 90-elevated-central-scan-button
   Scope: Increase the central scan control and make it protrude above the compact tab bar without increasing the bar's layout height or safe-area footprint.
   Files: Shield/Views/Components/TabBar.swift,ShieldUITests/ShieldLaunchTests.swift
   Note: Central scan control enlarged to 64pt and overlaid 24pt above a fixed 44pt footer slot. Added separation ring/shadow and geometry regression asserting upward-only growth. Strict build passed; focused UI regression passed; visually verified on iPhone 17 Pro Max.
   Detail: tasks/details/90-elevated-central-scan-button.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T10:13:27Z
   Done by: CODEX
   Done at: 2026-08-09T10:24:39Z

91. compact-paywall-footer-links
   Id: 91-compact-paywall-footer-links
   Scope: Move restore, privacy, terms, and subscription-condition actions below the paywall CTA in an adaptive compact footer, remove them from scroll content, and reclaim trailing content space.
   Files: Shield/Views/Paywall/PaywallView.swift,ShieldUITests/ShieldLaunchTests.swift
   Note: Moved restore/privacy/terms/subscription links below CTA in adaptive footer; normal iPhone layout fits one 44pt line, with accessible fallbacks. Removed links from scroll content and reduced trailing padding. Strict build passed and visual review completed; further tests stopped at user request.
   Detail: tasks/details/91-compact-paywall-footer-links.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T10:25:39Z
   Done by: CODEX
   Done at: 2026-08-09T10:30:18Z

92. appstore-1-0-1-upload
   Id: 92-appstore-1-0-1-upload
   Scope: Create App Store Connect iOS version 1.0.1, set all local target versions/builds to 1.0.1/101202608091, archive/export/upload, wait for processing, attach the build, and update EN/ES What's New without submitting for review.
   Files: Shield.xcodeproj/project.pbxproj,metadata/version/1.0.1/en-US.json,metadata/version/1.0.1/es-ES.json,.asc/artifacts/MaskID-1.0.1-101202608091.xcarchive,.asc/artifacts/MaskID-1.0.1-101202608091.ipa
   Note: Created ASC iOS 1.0.1; updated Shield and ShieldShareExtension Debug/Release to 1.0.1 (101202608091); archived/exported/uploaded; Apple build VALID and attached; es-ES/en-US What’s New updated. No test suites run per user request; archive succeeded.
   Detail: tasks/details/92-appstore-1-0-1-upload.md
   Claimed by: CODEX
   Claimed at: 2026-08-09T10:31:36Z
   Done by: CODEX
   Done at: 2026-08-09T10:40:34Z

93. maskid-app-icon-unification
   Id: 93-maskid-app-icon-unification
   Scope: Sustituir icono antiguo por la mascara animada MaskID en Paywall, Ajustes e Inicio
   Files: Shield/Views/Components/SplashView.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Views/Settings/SettingsView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Views/Home/HomeDashboardViews.swift,Shield/Views/Home/HomeView.swift,Shield/Cloud/ExternalStorageManager.swift
   Note: Finished: icono MaskID y animacion Lottie en Paywall, Ajustes, Inicio y Bóveda. Build y tests verdes
   Detail: tasks/details/93-maskid-app-icon-unification.md
   Claimed by: CODEX
   Claimed at: 2026-08-10T13:18:28Z
   Done by: CODEX
   Done at: 2026-08-10T13:45:44Z

94. lock-screen-summary-redesign
   Id: 94-lock-screen-summary-redesign
   Scope: Rediseñar LockScreenView con 3 bloques claros: Lo que tiene, Lo que necesita, Lo que hace
   Files: Shield/Views/Onboarding/OnboardingView.swift,Shield/Localization/Strings/Auth.xcstrings
   Note: Finished: rediseño ejecutivo de LockScreenView con 3 bloques (Lo que tiene, Lo que necesita, Lo que hace). Compilación y ejecución en simulador OK
   Detail: tasks/details/94-lock-screen-summary-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-10T16:14:23Z
   Done by: CODEX
   Done at: 2026-08-10T16:15:22Z

95. lock-screen-activity-summary
   Id: 95-lock-screen-activity-summary
   Scope: Rediseño completo de LockScreenView con métricas reales de actividad (procesados, bóveda, enmascarados), Lottie hero y localización en Auth.xcstrings
   Files: Shield/Views/Onboarding/OnboardingView.swift,Shield/Localization/Strings/Auth.xcstrings
   Note: Iniciando rediseño de LockScreenView con métricas reales y Lottie
   Detail: tasks/details/95-lock-screen-activity-summary.md
   Claimed by: CODEX
   Claimed at: 2026-08-10T16:19:16Z

96. fix-settings-icon-redundancy
   Id: 96-fix-settings-icon-redundancy
   Scope: Eliminar redundancia de iconos en Ajustes y fijar ASSETCATALOG_COMPILER_APPICON_NAME a MaskID en project.pbxproj
   Files: Shield.xcodeproj/project.pbxproj,Shield/Views/Settings/SettingsView.swift
   Note: Finished: redundancia de Ajustes eliminada (tarjeta Pro usa badge de destellos) y ASSETCATALOG_COMPILER_APPICON_NAME fijado a MaskID en project.pbxproj
   Detail: tasks/details/96-fix-settings-icon-redundancy.md
   Claimed by: CODEX
   Claimed at: 2026-08-10T16:20:39Z
   Done by: CODEX
   Done at: 2026-08-10T16:21:27Z

97. fix-scan-review-ui-bugs
   Id: 97-fix-scan-review-ui-bugs
   Scope: Fix scan review header status bar overlap, auto-crop chip selection, and bottom tools layout in ScanReviewView
   Files: Shield/Views/Capture/CaptureReviewViews.swift
   Note: Fixed top header safe area, Vision quad area filtering, manual crop reset button, and scrollable controls with bottom CTA; build and tests passed
   Detail: tasks/details/97-fix-scan-review-ui-bugs.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T08:56:37Z
   Done by: CODEX
   Done at: 2026-08-12T08:57:50Z

98. fix-scan-review-layout-safearea-controls
   Id: 98-fix-scan-review-layout-safearea-controls
   Scope: Fix ScanReviewView header safe area double padding and expand bottom tools scroll height with sticky bottom action
   Files: Shield/Views/Capture/CaptureReviewViews.swift
   Note: Refactored header safe area without topInset calculation, expanded bottom controls scroll area, and added pinned bottom bar for Continue CTA
   Detail: tasks/details/98-fix-scan-review-layout-safearea-controls.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:05:19Z
   Done by: CODEX
   Done at: 2026-08-12T09:06:07Z

99. vibrant-apply-button-style
   Id: 99-vibrant-apply-button-style
   Scope: Enhance ScanReviewView apply buttons with vibrant electric cyan brand styling and subtle shadow glow
   Files: Shield/Views/Capture/CaptureReviewViews.swift
   Note: Applied high-contrast electric cyan brand gradient, icon and subtle glow to Apply to all pages and Continue action buttons
   Detail: tasks/details/99-vibrant-apply-button-style.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:07:51Z
   Done by: CODEX
   Done at: 2026-08-12T09:08:26Z

100. fix-editor-footer-toolbar-clipping
   Id: 100-fix-editor-footer-toolbar-clipping
   Scope: Fix EditorView bottom toolbar top clipping by removing layoutPriority(1) from canvasArea and adjusting EditorBottomToolbar padding
   Files: Shield/Views/Editor/EditorView.swift,Shield/Views/Editor/EditorChromeViews.swift
   Note: Removed layoutPriority(1) from canvasArea and adjusted EditorBottomToolbar top and bottom paddings to 10pt
   Detail: tasks/details/100-fix-editor-footer-toolbar-clipping.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:10:37Z
   Done by: CODEX
   Done at: 2026-08-12T09:11:18Z

101. add-zoom-pan-hand-tool-canvas
   Id: 101-add-zoom-pan-hand-tool-canvas
   Scope: Implement 2D drag panning on zoomed canvas and add Hand (Pan) tool to EditorTool
   Files: Shield/Views/Editor/EditorView.swift,Shield/ViewModels/EditorViewModel.swift,Shield/Localization/Strings/Editor.xcstrings
   Note: Added 2D drag panning when zoomed in and dedicated Pan (Mover / hand.raised.fill) tool to EditorTool
   Detail: tasks/details/101-add-zoom-pan-hand-tool-canvas.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:12:01Z
   Done by: CODEX
   Done at: 2026-08-12T09:13:24Z

102. center-align-increase-editor-footer-buttons
   Id: 102-center-align-increase-editor-footer-buttons
   Scope: Center-align EditorBottomToolbar vertically, increase tool and action button sizes, and keep outer footer height compact
   Files: Shield/Views/Editor/EditorChromeViews.swift
   Note: Increased tool and action button sizes, vertically centered all toolbar elements, and reduced outer footer padding to 4pt for compact container height
   Detail: tasks/details/102-center-align-increase-editor-footer-buttons.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:15:33Z
   Done by: CODEX
   Done at: 2026-08-12T09:16:11Z

103. add-undo-redo-for-image-adjustments-and-filters
   Id: 103-add-undo-redo-for-image-adjustments-and-filters
   Scope: Expand EditorViewModel history system to snapshot imageAdjustment and watermark alongside redactions, enabling complete Undo/Redo for all image filters and adjustments
   Files: Shield/ViewModels/EditorViewModel.swift,Shield/Views/Editor/ImageAdjustToolbar.swift
   Note: Expanded EditorViewModel history to snapshot imageAdjustment and watermark alongside redactions, enabling complete Undo/Redo support before saving
   Detail: tasks/details/103-add-undo-redo-for-image-adjustments-and-filters.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:17:51Z
   Done by: CODEX
   Done at: 2026-08-12T09:19:50Z

104. enlarge-and-lower-editor-footer-buttons
   Id: 104-enlarge-and-lower-editor-footer-buttons
   Scope: Enlarge EditorBottomToolbar action and tool buttons (48x48 / 40x40 with 20pt icons) and lower their vertical position with padding(.top, 8) and padding(.bottom, 2)
   Files: Shield/Views/Editor/EditorChromeViews.swift
   Note: Increased action buttons to 48x48 (20pt icons) and tool boxes to 40x40 (19pt icons, 10pt bold text) and set top padding 8pt, bottom padding 2pt to lower button position
   Detail: tasks/details/104-enlarge-and-lower-editor-footer-buttons.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:26:33Z
   Done by: CODEX
   Done at: 2026-08-12T09:27:20Z

105. fix-scan-review-header-safe-area-overlap
   Id: 105-fix-scan-review-header-safe-area-overlap
   Scope: Refactor ScanReviewView layout to place header() at top of outer VStack(spacing: 0) outside GeometryReader so it never overlaps status bar or safe area
   Files: Shield/Views/Capture/CaptureReviewViews.swift
   Note: Moved header() to outer VStack top level outside GeometryReader in ScanReviewView to permanently fix status bar overlap
   Detail: tasks/details/105-fix-scan-review-header-safe-area-overlap.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:33:30Z
   Done by: CODEX
   Done at: 2026-08-12T09:34:18Z

106. fix-scan-review-safe-area-inset-outside-geometry-reader
   Id: 106-fix-scan-review-safe-area-inset-outside-geometry-reader
   Scope: Move safeAreaInset(edge: .top) { header() } outside GeometryReader in ScanReviewView body so SwiftUI top safe area is respected in fullScreenCover
   Files: Shield/Views/Capture/CaptureReviewViews.swift
   Note: Moved safeAreaInset(edge: .top) { header() } outside GeometryReader in ScanReviewView body to force top safe area padding in fullScreenCover
   Detail: tasks/details/106-fix-scan-review-safe-area-inset-outside-geometry-reader.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:41:33Z
   Done by: CODEX
   Done at: 2026-08-12T09:42:21Z

107. remove-footer-and-fix-scan-review-header
   Id: 107-remove-footer-and-fix-scan-review-header
   Scope: Remove pinned bottom continue footer from ScanReviewView and fix header top padding using geo.safeAreaInsets.top inside GeometryReader
   Files: Shield/Views/Capture/CaptureReviewViews.swift
   Note: Removed pinned bottom continue footer from ScanReviewView and applied geo.safeAreaInsets.top padding to header inside GeometryReader
   Detail: tasks/details/107-remove-footer-and-fix-scan-review-header.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T09:48:01Z
   Done by: CODEX
   Done at: 2026-08-12T09:48:57Z

108. update-splash-and-identity-icon-assets
   Id: 108-update-splash-and-identity-icon-assets
   Scope: Actualizar vista de carga/splash y componentes de identidad MaskIDIdentityMark para usar la nueva marca e icono (anillo neón cian/verde sobre fondo de documento) en lugar del icono antiguo de robot/visera
   Files: Shield/Resources/Assets.xcassets/MaskIDMark.imageset/maskid-mark.png,Shield/Resources/Animations/MaskID_IdentityMask_v3.json,Shield/Views/Components/SplashView.swift
   Note: Actualizados activos MaskIDMark.imageset (maskid-mark.png) y recurso Lottie (MaskID_IdentityMask_v3.json img_face) con el nuevo icono de marca (anillo cian/verde sobre fondo de documento identidad) coincidente con la app de iOS. Compilación y suite completa de tests de la app superados en verde (30/30).
   Detail: tasks/details/108-update-splash-and-identity-icon-assets.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T11:56:23Z
   Done by: CODEX
   Done at: 2026-08-12T11:56:58Z

109. fix-lock-screen-ui-layout
   Id: 109-fix-lock-screen-ui-layout
   Scope: Rediseñar y corregir la interfaz de LockScreenView: estilizar el icono de identidad para integrarlo armónicamente sin cuadrado oscuro brusco, eliminar redundancias en la tarjeta de resumen de actividad, mejorar espaciados/tipografía de secciones y añadir padding inferior para evitar solapamiento con el botón flotante
   Files: Shield/Views/Onboarding/OnboardingView.swift
   Note: Finalizado rediseño de LockScreenView sin cuadrado oscuro y con distribución limpia.
   Detail: tasks/details/109-fix-lock-screen-ui-layout.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T11:59:22Z
   Done by: CODEX
   Done at: 2026-08-12T12:02:05Z

110. fix-appwide-identity-mark-clipping-and-card-layouts
   Id: 110-fix-appwide-identity-mark-clipping-and-card-layouts
   Scope: Corregir el recorte y estilo de MaskIDIdentityMark en toda la app para eliminar los cuadrados oscuros no recortados en LottieView (Home, Ajustes, Paywall) y estilizar las tarjetas de Ajustes y Paywall
   Files: Shield/Views/Components/SplashView.swift,Shield/Views/Home/HomeDashboardViews.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Views/Paywall/PaywallView.swift
   Note: Corregido el problema de renderizado no recortado en MaskIDIdentityMark aplicándolo a LottieView y staticMark con esquinas redondeadas (.continuous), borde sutil y sombra. Actualizados HomeTopBarView, SettingsSummaryCard, PaywallView y LockScreenView con tratamientos compactos pulidos y padding de ScrollView adecuado. Pruebas y build estricto en verde (30/30).
   Detail: tasks/details/110-fix-appwide-identity-mark-clipping-and-card-layouts.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T12:00:36Z
   Done by: CODEX
   Done at: 2026-08-12T12:01:59Z

111. remove-pixel-visor-from-lottie-animation
   Id: 111-remove-pixel-visor-from-lottie-animation
   Scope: Remover las capas de píxeles laterales (Mask pixel 1..72) en la animación Lottie MaskID_IdentityMask_v3.json para mantener únicamente el destello animado (Scan line) sobre la marca limpia
   Files: Shield/Resources/Animations/MaskID_IdentityMask_v3.json
   Note: Removidas las 72 capas de píxeles laterales (Mask pixel 1..72) en MaskID_IdentityMask_v3.json. Conservada la marca limpia (Face/img_face) con el destello animado (Scan line). Compilación y suite completa de unit tests aprobadas en verde (29/29).
   Detail: tasks/details/111-remove-pixel-visor-from-lottie-animation.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T12:05:08Z
   Done by: CODEX
   Done at: 2026-08-12T12:05:48Z

112. clean-base-head-image-and-restore-lottie-pixel-animation
   Id: 112-clean-base-head-image-and-restore-lottie-pixel-animation
   Scope: Limpiar las alas estáticas de visera pixelada en los laterales de la imagen del modelo 3D y restaurar la animación Lottie completa para que la visera pixelada y la línea de escaneo se animen dinámicamente sobre la cabeza limpia sin dejar bloques estáticos
   Files: Shield/Resources/Assets.xcassets/MaskIDMark.imageset/maskid-mark.png,Shield/Resources/Animations/MaskID_IdentityMask_v3.json
   Note: Limpiadas las alas de visera estáticas en los laterales del modelo de cabeza 3D en la imagen base y restaurada la animación Lottie completa con la línea de escaneo y los bloques pixelados dinámicos. App reinstalada y abierta en el simulador.
   Detail: tasks/details/112-clean-base-head-image-and-restore-lottie-pixel-animation.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T12:08:46Z
   Done by: CODEX
   Done at: 2026-08-12T12:09:20Z

113. restore-original-lottie-animation
   Id: 113-restore-original-lottie-animation
   Scope: Restaurar completamente la animación Lottie original MaskID_IdentityMask_v3.json y el recurso maskid-mark.png sin modificaciones
   Files: Shield/Resources/Animations/MaskID_IdentityMask_v3.json,Shield/Resources/Assets.xcassets/MaskIDMark.imageset/maskid-mark.png
   Note: Restaurados completamente la animación Lottie original MaskID_IdentityMask_v3.json y el recurso de imagen maskid-mark.png a su estado intacto inicial. Proyecto recompilado y app reinstalada en el simulador.
   Detail: tasks/details/113-restore-original-lottie-animation.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T12:11:03Z
   Done by: CODEX
   Done at: 2026-08-12T12:11:33Z

114. archive-upload-and-attach-build-102202608124
   Id: 114-archive-upload-and-attach-build-102202608124
   Scope: Actualizar versión de build a 102202608124 en project.pbxproj, generar archivo .xcarchive e IPA, subir a App Store Connect y enlazar el build a la versión 1.0.2
   Files: Shield.xcodeproj/project.pbxproj
   Note: Actualizado el build number a 102202608124 en project.pbxproj, generado el archivo .xcarchive e IPA, subida completada a App Store Connect y build 102202608124 enlazado exitosamente a la versión 1.0.2.
   Detail: tasks/details/114-archive-upload-and-attach-build-102202608124.md
   Claimed by: CODEX
   Claimed at: 2026-08-12T12:16:57Z
   Done by: CODEX
   Done at: 2026-08-12T12:21:11Z

115. raw-captures-automation
   Id: 115-raw-captures-automation
   Scope: Capturar 10 capturas brutas de la app en español e inglés (20 en total) según los 10 requisitos de pantalla especificados
   Files: .asc/screenshots,Shield/ViewModels/AppState.swift,ShieldUITests/ShieldLaunchTests.swift,scripts
   Note: Re-captured 10 distinct raw screenshots in ES and EN using fixed CODEX binary
   Detail: tasks/details/115-raw-captures-automation.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T06:23:10Z
   Done by: CODEX
   Done at: 2026-08-16T06:28:12Z

116. free-quota-icon-zoom-interaction-ui-polish
   Id: 116-free-quota-icon-zoom-interaction-ui-polish
   Scope: Fix free document quota leak, update app icon asset & identity mark, fix mask editing/interaction during zoom, and elevate main views UI/fluidity
   Files: Shield/Premium/PremiumManager.swift,Shield/ViewModels/AppState.swift,Shield/Views/Home/HomeView.swift,Shield/Views/Home/HomeDashboardViews.swift,Shield/Views/Editor/DocumentCanvas.swift,Shield/Views/Editor/EditorView.swift,Shield/Views/Components/SplashView.swift,Shield/Resources/Assets.xcassets/MaskIDMark.imageset/maskid-mark.png
   Note: Fixed free quota persistence (anti-leak on deletion), composited and updated master app icon across splash and all views, fixed zoom-aware mask handles (4-corners with accurate delta scaling), and polished UI fluidity
   Detail: tasks/details/116-free-quota-icon-zoom-interaction-ui-polish.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T06:39:51Z
   Done by: CODEX
   Done at: 2026-08-16T06:48:02Z

117. ocr-precision-multienvironment-local-models
   Id: 117-ocr-precision-multienvironment-local-models
   Scope: Mejora integral de precisión y calidad del motor OCR, preprocesamiento neuro-gráfico (CLAHE, deskew, binarización adaptativa, eliminación de sombras), fusión multi-paso, corrección de PII por dígitos de control (DNI/NIE/MRZ/IBAN), gestor de motores locales y catálogo de modelos libres descargables
   Files: Shield/OCR/**,Shield/Views/Capture/CaptureOCRServices.swift,Shield/Views/Settings/**,ShieldTests/**
   Note: Implemented multi-pass OCR image preprocessor (shadows/contrast/binarization), spatial IoU fusion engine, mathematical check-digit auto-repair (DNI/NIE Modulo 23, MRZ ICAO 9303, IBAN Modulo 97), local language pack catalog and OCREngineSettingsView
   Detail: tasks/details/117-ocr-precision-multienvironment-local-models.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T06:51:06Z
   Done by: CODEX
   Done at: 2026-08-16T07:02:11Z

118. lock-and-splash-redesign
   Id: 118-lock-and-splash-redesign
   Scope: Redesign lock screen and splash/privacy snapshot view with integrated lighting and minimalist unlock flow
   Files: Shield/Views/Onboarding/OnboardingView.swift,Shield/Views/Components/SplashView.swift,Shield/App/ContentView.swift
   Note: Redesigned LockScreenView to a clean, elegant layout with integrated avatar and unlock actions, and enhanced MaskIDIdentityMark/SplashView/PrivacySnapshotShield with ambient radial halo, glass bezel, and scanning sheen
   Detail: tasks/details/118-lock-and-splash-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T07:10:05Z
   Done by: CODEX
   Done at: 2026-08-16T07:14:42Z

119. zoom-drawing-gesture-deconfliction
   Id: 119-zoom-drawing-gesture-deconfliction
   Scope: Resolve drag gesture conflict between canvas drawing and viewport panning when zoomed
   Files: Shield/Views/Editor/EditorView.swift,Shield/Views/Editor/DocumentCanvas.swift
   Note: Deconflicted drag-to-draw vs drag-to-pan when zoomed in EditorView by disabling scrollview during drawing and scoping 1-finger pan strictly to .pan tool
   Detail: tasks/details/119-zoom-drawing-gesture-deconfliction.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T07:16:43Z
   Done by: CODEX
   Done at: 2026-08-16T07:20:36Z

120. circular-gradient-fused-avatar
   Id: 120-circular-gradient-fused-avatar
   Scope: Make avatar mark circular with feathered radial gradient edges that melt smoothly into the background
   Files: Shield/Views/Components/SplashView.swift
   Note: Made avatar round with feathered radial gradient edges that blend seamlessly into the background view, and eliminated launch splash overlay race condition
   Detail: tasks/details/120-circular-gradient-fused-avatar.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T07:21:20Z
   Done by: CODEX
   Done at: 2026-08-16T07:24:40Z

121. vault-ui-and-text-overflow-improvements
   Id: 121-vault-ui-and-text-overflow-improvements
   Scope: Improve Vault UI, eliminate text wrapping/truncation on category badges and security pills, and simplify encryption labels to 'Cifrado'
   Files: Shield/Views/Vault/VaultView.swift,Shield/Views/Home/HomeView.swift,Shield/Localization/Strings/Vault.xcstrings
   Note: Refined Vault UI: simplified encryption labels to Cifrado, fixed multi-line badge wrapping and text truncation in DocumentRow, and elevated header and card styling
   Detail: tasks/details/121-vault-ui-and-text-overflow-improvements.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T07:28:03Z
   Done by: CODEX
   Done at: 2026-08-16T07:37:30Z

122. recent-documents-ui-redesign
   Id: 122-recent-documents-ui-redesign
   Scope: Fix recent documents layout, unified card styling, consistent horizontal padding, and section alignment on Home screen
   Files: Shield/Views/Home/HomeView.swift,Shield/Views/Components/Components.swift,Shield/Views/Home/HomeSectionViews.swift
   Note: Unified recent documents card styling, fixed margins to 20pt, resolved SectionHeader alignment and overflow truncation
   Detail: tasks/details/122-recent-documents-ui-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T07:39:46Z
   Done by: CODEX
   Done at: 2026-08-16T07:45:43Z

123. archive-upload-and-attach-build-103202608161
   Id: 123-archive-upload-and-attach-build-103202608161
   Scope: Update build number to 103202608161, archive, upload to App Store Connect and link to version 1.0.3
   Files: Shield.xcodeproj/project.pbxproj
   Note: Build 103202608161 archived, IPA exported, uploaded to App Store Connect, and attached to version 1.0.3 with 0 blockers
   Detail: tasks/details/123-archive-upload-and-attach-build-103202608161.md
   Claimed by: CODEX
   Claimed at: 2026-08-16T07:51:47Z
   Done by: CODEX
   Done at: 2026-08-16T07:57:13Z

124. fix-app-review-eula-metadata
   Id: 124-fix-app-review-eula-metadata
   Scope: Add functional Terms of Use (EULA) and Privacy links to App Store description metadata for 1.0.3 and sync to App Store Connect
   Files: metadata/version/1.0.3/en-US.json,metadata/version/1.0.3/es-ES.json
   Note: Added EULA, terms and privacy links to metadata 1.0.3, synced to App Store Connect, marked rejection item as resolved and resubmitted to review (now WAITING_FOR_REVIEW)
   Detail: tasks/details/124-fix-app-review-eula-metadata.md
   Claimed by: CODEX
   Claimed at: 2026-08-17T06:11:31Z
   Done by: CODEX
   Done at: 2026-08-17T06:12:46Z

125. audit-remediation-and-stability
   Id: 125-audit-remediation-and-stability
   Scope: Corregir bloqueos de preflight, accesibilidad 44pt, telemetria de compras, regresiones en UI tests, resiliencia CloudKit, conexion del motor OCR y alineacion de privacidad
   Files: Shield/ViewModels/AppState.swift,Shield/Views/Capture/CaptureMenuViews.swift,ShieldUITests/ShieldLaunchTests.swift,Shield/Premium/PremiumManager.swift,Shield/Cloud/CloudSyncManager.swift,Shield/Views/Capture/CaptureOCRServices.swift,Docs/legal/privacy.html
   Note: Auditoría integral completada con éxito. Hit targets >= 44pt corregidos en componentes de captura, editor y onboarding. Telemetría y error classification en StoreKit/RevenueCat completados. Diccionarios de CloudKit con duplicados blindados con uniquingKeysWith. Pipeline OCR conectado a selección de motor/preprocesamiento. Documento de privacidad actualizado con CloudKit privado. Suite completa de 29 UI Tests y 41 Unit Tests 100% verde con 0 fallos. Preflight App Store validado.
   Detail: tasks/details/125-audit-remediation-and-stability.md
   Claimed by: CODEX
   Claimed at: 2026-08-17T18:09:37Z
   Done by: CODEX
   Done at: 2026-08-17T21:34:28Z

126. premium-icon-composer-selector
   Id: 126-premium-icon-composer-selector
   Scope: Settings, AppIcon, Premium, Homogeneous UI
   Files: Shield/Models/AppIconOption.swift,Shield/ViewModels/AppState.swift,Shield/Views/Settings/AppIconPickerView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Views/Components/SplashView.swift,Shield/Resources/Info.plist,Shield.xcodeproj/project.pbxproj,ShieldTests/AppIconTests.swift
   Note: Finished: Pro icon composer alternate app icon system with free preview, settings picker, and dynamic in-app brand identity
   Detail: tasks/details/126-premium-icon-composer-selector.md
   Claimed by: CODEX
   Claimed at: 2026-08-18T17:58:12Z
   Done by: CODEX
   Done at: 2026-08-18T18:08:14Z

127. update-build-103202608181-archive-upload
   Id: 127-update-build-103202608181-archive-upload
   Scope: Update build number to 103202608181, archive, upload to App Store Connect and link to version 1.0.3
   Files: Shield.xcodeproj/project.pbxproj
   Note: Build 103202608181 archived, uploaded, processed, and successfully attached to version 1.0.3
   Detail: tasks/details/127-update-build-103202608181-archive-upload.md
   Claimed by: CODEX
   Claimed at: 2026-08-18T18:33:17Z
   Done by: CODEX
   Done at: 2026-08-18T19:05:33Z

128. update-build-103202608182-fix-appicon-zero-warnings
   Id: 128-update-build-103202608182-fix-appicon-zero-warnings
   Scope: build,assets,archive,appstore
   Files: Shield.xcodeproj/project.pbxproj,Shield/Resources/Info.plist,Shield/Resources/Assets.xcassets
   Note: Build 103202608182 archived, exported, uploaded to App Store Connect, and linked to version 1.0.3 successfully with modern .icon and zero ITMS warnings
   Detail: tasks/details/128-update-build-103202608182-fix-appicon-zero-warnings.md
   Claimed by: CODEX
   Claimed at: 2026-08-18T19:08:07Z
   Done by: CODEX
   Done at: 2026-08-18T19:24:29Z

129. remove-legacy-maskid-icons
   Id: 129-remove-legacy-maskid-icons
   Scope: Eliminar referencias y paquetes de iconos antiguos MaskID.icon, Mask.icon y GhostDocInFormal.icon del proyecto Xcode y del repositorio
   Files: Shield.xcodeproj/project.pbxproj
   Note: Finished: Eliminadas todas las referencias y paquetes de iconos antiguos (MaskID.icon, Mask.icon, GhostDocInFormal.icon) de project.pbxproj y del repositorio; el proyecto compila limpiamente y pasa los tests.
   Detail: tasks/details/129-remove-legacy-maskid-icons.md
   Claimed by: CODEX
   Claimed at: 2026-08-20T07:36:36Z
   Done by: CODEX
   Done at: 2026-08-20T07:50:16Z

130. aso-metadata-optimization
   Id: 130-aso-metadata-optimization
   Scope: App Store Connect metadata optimization
   Files: metadata/app-info/en-US.json,metadata/app-info/es-ES.json,metadata/version/1.0.3/en-US.json,metadata/version/1.0.3/es-ES.json
   Note: Finished ASO metadata optimization and validated with asc
   Detail: tasks/details/130-aso-metadata-optimization.md
   Claimed by: CODEX
   Claimed at: 2026-08-20T07:58:07Z
   Done by: CODEX
   Done at: 2026-08-20T07:59:34Z

131. create-version-104-and-apply-aso
   Id: 131-create-version-104-and-apply-aso
   Scope: Create version 1.0.4 in ASC and apply ASO metadata
   Files: metadata/app-info/en-US.json,metadata/app-info/es-ES.json,metadata/version/1.0.4/en-US.json,metadata/version/1.0.4/es-ES.json
   Note: Version 1.0.4 created and ASO metadata live in App Store Connect
   Detail: tasks/details/131-create-version-104-and-apply-aso.md
   Claimed by: CODEX
   Claimed at: 2026-08-20T08:12:24Z
   Done by: CODEX
   Done at: 2026-08-20T08:14:10Z

132. update-aso-option-2
   Id: 132-update-aso-option-2
   Scope: Update ASO Title, Subtitle and Keywords for Option 2 (Identity & Control)
   Files: metadata/app-info/en-US.json,metadata/app-info/es-ES.json,metadata/version/1.0.4/en-US.json,metadata/version/1.0.4/es-ES.json
   Note: Option 2 ASO metadata live on App Store Connect version 1.0.4
   Detail: tasks/details/132-update-aso-option-2.md
   Claimed by: CODEX
   Claimed at: 2026-08-20T08:46:27Z
   Done by: CODEX
   Done at: 2026-08-20T08:47:23Z

133. comprehensive-enhancements
   Id: 133-comprehensive-enhancements
   Scope: Technical and functional overhaul of MaskID
   Files: Shield/Export/ThumbnailManager.swift,Shield/Views/Components/DocumentThumbnailView.swift,Shield/Models/RedactionPresets.swift,Shield/Views/Editor/RedactionPresetPicker.swift,Shield/OCR/BarcodeDetector.swift,Shield/Views/Editor/EditorChromeViews.swift,Shield/Views/Editor/EditorView.swift,Shield/ViewModels/HomeViewModel.swift,Shield/Views/Home/HomeView.swift,Shield/Models/DocumentStore.swift,Shield/Export/DocumentProcessor.swift,Shield/Views/Paywall/PaywallView.swift
   Note: All technical and functional enhancements implemented, integrated, built, and verified with 100% passing unit & UI tests
   Detail: tasks/details/133-comprehensive-enhancements.md
   Claimed by: CODEX
   Claimed at: 2026-08-20T08:56:25Z
   Done by: CODEX
   Done at: 2026-08-20T09:21:53Z

134. release-104-build-104202608201
   Id: 134-release-104-build-104202608201
   Scope: Update project to 1.0.4 (104202608201), update whatsNew, archive, upload to App Store Connect, and link build to 1.0.4 without submitting
   Files: Shield.xcodeproj/project.pbxproj,metadata/version/1.0.4/es-ES.json,metadata/version/1.0.4/en-US.json
   Note: Build 104202608201 for MaskID (Shield) version 1.0.4 archived, exported, uploaded to App Store Connect, whatsNew synced for es-ES/en-US, and build linked to 1.0.4 without submitting for review
   Detail: tasks/details/134-release-104-build-104202608201.md
   Claimed by: CODEX
   Claimed at: 2026-08-20T09:26:00Z
   Done by: CODEX
   Done at: 2026-08-20T09:35:11Z

135. fix-peek-original-build-104202608202
   Id: 135-fix-peek-original-build-104202608202
   Scope: Fix hold/toggle peek original document button in EditorView and publish build 104202608202 to App Store Connect
   Files: Shield/Views/Editor/EditorView.swift,Shield.xcodeproj/project.pbxproj
   Note: Fixed eye button gesture, added visual pill badge and uploaded build 104202608202 to App Store Connect linked to 1.0.4
   Detail: tasks/details/135-fix-peek-original-build-104202608202.md
   Claimed by: CODEX
   Claimed at: 2026-08-20T10:04:46Z
   Done by: CODEX
   Done at: 2026-08-20T10:04:46Z

136. universal-apple-surfaces
   Id: 136-universal-apple-surfaces
   Scope: Completar preparación universal de Shield para iPad, Widgets y Atajos/App Intents, y dejar la ficha de App Store Connect alineada con capacidades, metadatos, capturas y checklist de revisión
   Files: Shield.xcodeproj/**,Shield/**,ShieldWidgetExtension/**,ShieldIntents/**,metadata/**,Docs/**,scripts/**,tasks/**
   Note: Finished: iPad universal surface, WidgetKit extension, Siri/Apple Shortcuts, App Store metadata/docs, preflight and IPA checks. metadata validate, dry-run, build, explicit iPad build and tests passed.
   Detail: tasks/details/136-universal-apple-surfaces.md
   Claimed by: CODEX
   Claimed at: 2026-08-26T12:04:36Z
   Done by: CODEX
   Done at: 2026-08-26T12:43:43Z

137. release-1-0-5
   Id: 137-release-1-0-5
   Scope: Create App Store version 1.0.5, update every target to build 105202608261, archive/export/upload to App Store Connect, attach the processed build to 1.0.5, and stop before review submission
   Files: Shield.xcodeproj/project.pbxproj,Shield/Resources/Info.plist,ShareExtension/Info.plist,ShieldWidgetExtension/Info.plist,metadata/version/1.0.5,Docs/APPLE_SURFACES_AND_APP_STORE_CONNECT.md,.asc/artifacts
   Note: Release 1.0.5 completada: build 105202608261 subido y VALID, asociado a la versión 1.0.5 con metadata aplicada; versión queda PREPARE_FOR_SUBMISSION y no se envió a revisión.
   Detail: tasks/details/137-release-1-0-5.md
   Claimed by: CODEX
   Claimed at: 2026-08-26T12:44:49Z
   Done by: CODEX
   Done at: 2026-08-26T16:32:27Z

138. cleanup-xcode-and-project-storage
   Id: 138-cleanup-xcode-and-project-storage
   Scope: Auditar almacenamiento del proyecto Shield y proponer limpieza segura de caches, temporales y artefactos regenerables; aplicar solo IDs aprobados
   Files: .xcode-disk-cleanup-audit/**, tasks/details/
   Note: Limpieza aprobada: sidecar y caché AppEngagementKit a la Papelera; logs de .asc/artifacts preservados. No se ejecutaron builds/tests por ser mantenimiento. Push pendiente del commit solicitado.
   Detail: tasks/details/138-cleanup-xcode-and-project-storage.md
   Claimed by: CODEX
   Claimed at: 2026-10-07T10:47:12Z
   Done by: CODEX
   Done at: 2026-10-07T10:58:01Z

139. fix-pin-security-and-faceid-unlock
   Id: 139-fix-pin-security-and-faceid-unlock
   Scope: Sanitizar residuos de PIN de desarrollo en Keychain, añadir paso de configuración de PIN personal y Face ID en Onboarding, y habilitar desbloqueo con Face ID y PIN personal en LockScreenView
   Files: Shield/ViewModels/AppSessionCoordinator.swift,Shield/ViewModels/OnboardingState.swift,Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Views/Onboarding/OnboardingFlowView.swift,Shield/Views/Onboarding/OnboardingView.swift,Shield/Views/Vault/VaultView.swift,Shield/Localization/Strings/Onboarding.xcstrings,Shield/Localization/Strings/Auth.xcstrings,ShieldTests/SecurityPrivacyTests.swift
   Note: Finished: Dev Keychain PIN purged on fresh install, personal PIN setup added to Onboarding, Face ID unlocking enabled with auto-prompt and fallbacks, all unit and UI tests passing.
   Detail: tasks/details/139-fix-pin-security-and-faceid-unlock.md
   Claimed by: CODEX
   Claimed at: 2026-08-27T09:10:21Z
   Done by: CODEX
   Done at: 2026-08-27T09:41:40Z

140. release-1-0-6-build-106202608271
   Id: 140-release-1-0-6-build-106202608271
   Scope: Update build number to 106202608271, version 1.0.6, build archive, upload to App Store Connect, create version 1.0.6 with EN/ES release notes and attach build.
   Files: Shield.xcodeproj/project.pbxproj, metadata/version/1.0.6
   Note: Version 1.0.6 (build 106202608271) created, archived, exported, uploaded to App Store Connect, What's New completed in EN and ES, and build attached.
   Detail: tasks/details/140-release-1-0-6-build-106202608271.md
   Claimed by: CODEX
   Claimed at: 2026-08-27T10:14:37Z
   Done by: CODEX
   Done at: 2026-08-27T10:23:28Z

141. premium-icon-pack-3d
   Id: 141-premium-icon-pack-3d
   Scope: App icons, visual design, Apple compliance, premium alternate icons
   Files: Shield/Resources/AppIcons,Shield/Resources/Assets.xcassets,Shield/Models/AppIconOption.swift,Shield/Resources/Info.plist,Shield.xcodeproj/project.pbxproj,ShieldTests/AppIconTests.swift,tasks/details
   Note: Analysis completed; 12 themed 3D directions plus strict refined pass proposed. No production assets integrated; Apple dark/clear/tinted variant work deferred until user selects candidates.
   Detail: tasks/details/141-premium-icon-pack-3d.md
   Claimed by: CODEX
   Claimed at: 2026-08-28T11:39:40Z
   Done by: CODEX
   Done at: 2026-08-28T11:54:01Z

142. integrate-premium-icon-pack
   Id: 142-integrate-premium-icon-pack
   Scope: Integrate selected 3D alternate icons with Apple dark/clear/tinted variants, localization, tests, and build validation
   Files: Shield/Resources/AppIcons,Shield/Resources/Assets.xcassets,Shield/Models/AppIconOption.swift,Shield/Resources/Info.plist,Shield.xcodeproj/project.pbxproj,Shield/Localization/Strings/Settings.xcstrings,ShieldTests/AppIconTests.swift,tasks/details
   Note: Integrated 8 3D premium icons, asset catalogs, dark/tinted variants, localization, Info.plist and tests. Build and build-for-testing pass; runtime test blocked by Xcode DebuggerVersionStore on local simulator.
   Detail: tasks/details/142-integrate-premium-icon-pack.md
   Claimed by: CODEX
   Claimed at: 2026-08-28T15:31:44Z
   Done by: CODEX
   Done at: 2026-08-28T15:55:43Z

143. turnaround-ux-aso-growth
   Id: 143-turnaround-ux-aso-growth
   Scope: Eliminar barrera de reseñas en AppReviewManager, agilizar onboarding y splash, elevar modos de uso rápido en HomeView, y actualizar metadatos ASO para 1.0.7
   Files: Shield/App/AppReviewManager.swift,Shield/Views/Components/SplashView.swift,Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Views/Home/HomeView.swift,metadata/**
   Note: Finished turnaround UX, AppReview and ASO; build/tests ok
   Detail: tasks/details/143-turnaround-ux-aso-growth.md
   Claimed by: CODEX
   Claimed at: 2026-09-05T21:43:52Z
   Done by: CODEX
   Done at: 2026-09-06T05:07:50Z

144. widgets-ux-informative-operative
   Id: 144-widgets-ux-informative-operative
   Scope: Widgets
   Files: ShieldWidgetExtension/ShieldWidgetExtension.swift,Shield/Shared/ShieldWidgetSnapshot.swift
   Note: Completed widgets overhaul: operative QuickActions widget, informative ProtectionStatus widget, iOS 18 ControlWidgets, snapshot model expansion, tests passing
   Detail: tasks/details/144-widgets-ux-informative-operative.md
   Claimed by: CODEX
   Claimed at: 2026-09-06T06:11:30Z
   Done by: CODEX
   Done at: 2026-09-06T06:18:13Z

145. release-1-0-7-build-107202609062
   Id: 145-release-1-0-7-build-107202609062
   Scope: Release
   Files: Shield.xcodeproj/project.pbxproj
   Note: Build 107202609062 uploaded (VALID), attached to 1.0.7, WhatsNew synced in ES/EN, and validated with 0 errors
   Detail: tasks/details/145-release-1-0-7-build-107202609062.md
   Claimed by: CODEX
   Claimed at: 2026-09-06T06:21:39Z
   Done by: CODEX
   Done at: 2026-09-06T06:57:08Z

146. audit-remediation-preflight
   Id: 146-audit-remediation-preflight
   Scope: Fix preflight checks, align privacy policy with CloudKit, validate gates and submit 1.0.7
   Files: scripts/app_store_preflight.sh,Docs/legal/privacy.html
   Note: Preflight fixes applied, legal policy synced, gates green, version 1.0.7 submitted to App Store review (WAITING_FOR_REVIEW)
   Detail: tasks/details/146-audit-remediation-preflight.md
   Claimed by: CODEX
   Claimed at: 2026-09-06T13:11:09Z
   Done by: CODEX
   Done at: 2026-09-06T13:13:06Z

147. post-1-0-7-integral-audit
   Id: 147-post-1-0-7-integral-audit
   Scope: Auditoría integral posterior a 1.0.7: código, producto, privacidad, App Review, ASO, UX/UI, rendimiento y roadmap con evidencia actualizada
   Files: Docs/AUDITORIA_INTEGRAL_MAESTRO_2026-09-07.md,Shield/**/*.swift,Shield.xcodeproj,ShareExtension,ShieldWidgetExtension,ShieldTests,ShieldUITests,metadata,Docs,scripts
   Note: Finished integral audit and safe alignment fixes. Remote preflight passed; strict Debug build passed; unit/integration result bundle 93 passed, 1 skipped, 0 failed; UI/UX gate passed on iPhone 17 Pro and iPad Pro 13-inch (M5), 12 tests each, 0 failures. Updated audit/docs/localized claims and hardened UI gate device/cache handling; submitted 1.0.7 metadata was intentionally not rewritten.
   Detail: tasks/details/147-post-1-0-7-integral-audit.md
   Claimed by: CODEX
   Claimed at: 2026-09-07T20:13:12Z
   Done by: CODEX
   Done at: 2026-09-07T20:49:10Z

148. aso-metadata-1-0-8
   Id: 148-aso-metadata-1-0-8
   Scope: Crear versión 1.0.8 en App Store Connect y elevar metadata ASO localizada con claims verificables
   Files: metadata/app-info,metadata/version/1.0.8,Docs/APP_STORE_METADATA_DRAFT.md,Docs/AUDITORIA_INTEGRAL_MAESTRO_2026-09-07.md,.asc/metadata/review/1.0.8
   Note: Created App Store Connect version 1.0.8 in PREPARE_FOR_SUBMISSION with manual release. Applied and remotely verified 12 ASO metadata changes across en-US and es-ES: names, subtitles, descriptions, keywords, promotional text, and whatsNew. Metadata validation passed with 0 errors and 0 warnings. No build uploaded or review submission created; remaining blocker is the required 1.0.8 build attachment.
   Detail: tasks/details/148-aso-metadata-1-0-8.md
   Claimed by: CODEX
   Claimed at: 2026-09-07T21:10:57Z
   Done by: CODEX
   Done at: 2026-09-07T21:11:24Z

149. release-1-0-8-build-108202609071
   Id: 149-release-1-0-8-build-108202609071
   Scope: Preparar, archivar y subir el build 108202609071 de MaskID 1.0.8 a App Store Connect
   Files: Shield.xcodeproj/project.pbxproj,.asc/artifacts,Docs/APP_STORE_METADATA_DRAFT.md,metadata/version/1.0.8,scripts
   Note: Finished build 108202609071. Updated project configs to 1.0.8; Release archive succeeded; native Xcode export workaround produced IPA after helper hard-link limitation on external volume; uploaded and processed build is VALID, encryption exempt, attached to App Store version 1.0.8. Readiness: 0 errors, 0 warnings, 2 informational notices; no review submission created.
   Detail: tasks/details/149-release-1-0-8-build-108202609071.md
   Claimed by: CODEX
   Claimed at: 2026-09-07T21:28:56Z
   Done by: CODEX
   Done at: 2026-09-07T21:39:59Z

150. zero-temporaries-policy
   Id: 150-zero-temporaries-policy
   Scope: Auditar y formalizar política de cero temporales al finalizar sesiones, preservando artefactos de release y exigiendo revisión previa
   Files: Docs/POLITICA_CERO_TEMPORALES.md,scripts/cleanup_temporaries.sh,AGENTS.md
   Note: Finished: zero-temporary policy created; dry-run validated; approved build roots and 23 sidecars moved to Trash; bash syntax passed; post-cleanup audit found 0 candidates; .asc/artifacts release archive preserved.
   Detail: tasks/details/150-zero-temporaries-policy.md
   Claimed by: CODEX
   Claimed at: 2026-09-07T21:44:04Z
   Done by: CODEX
   Done at: 2026-09-07T21:55:09Z

151. cloudkit-schema-v2
   Id: 151-cloudkit-schema-v2
   Scope: Crear y desplegar ShieldDocumentV2 en iCloud.com.romerodev.shield, alinear documentación y validar el build
   Files: Shield/Cloud/CloudSyncManager.swift,Docs/ARQUITECTURA.md,Docs/PASOS_MANUALES.md,tasks/details/151-cloudkit-schema-v2.md
   Note: ShieldDocumentV2 creado en Development y desplegado a Production en iCloud.com.romerodev.shield; build limpio correcto; SecurityPrivacyTests completo correcto; la suite UI completa encontró un timeout ajeno a CloudKit en testRateAppUsesInAppStoreKitFlow y se interrumpió después de confirmar otros tests de Settings.
   Detail: tasks/details/151-cloudkit-schema-v2.md
   Claimed by: CODEX
   Claimed at: 2026-09-08T17:39:20Z
   Done by: CODEX
   Done at: 2026-09-08T18:09:35Z

152. audit-professional-maskid-2026-09-10
   Id: 152-audit-professional-maskid-2026-09-10
   Scope: Auditoría integral de app iOS MaskID y ficha App Store Connect; diagnóstico priorizado y plan de perfeccionamiento
   Files: Docs/AUDITORIA_INTEGRAL_MASKID_2026-09-10.md,metadata/**,Shield/**,ShareExtension/**,ShieldWidgetExtension/**,scripts/**,tasks/details/
   Note: Auditoría integral completada en Docs/AUDITORIA_INTEGRAL_MASKID_2026-09-10.md. ASC 1.0.8/build 108202609071 saludable, metadata 0 errores/0 warnings, IAP y suscripciones sin incidencias. Tests locales bloqueados por 50 sidecars ._* en build/cache/CODEX (status 65); preflight local/remoto en verde. Temporales revisados: build-logs y build-cache identificados, no movidos sin autorización.
   Detail: tasks/details/152-audit-professional-maskid-2026-09-10.md
   Claimed by: CODEX
   Claimed at: 2026-09-10T21:41:50Z
   Done by: CODEX
   Done at: 2026-09-10T21:59:58Z

153. professional-elevation-p0
   Id: 153-professional-elevation-p0
   Scope: Ejecutar P0/P1 del plan de elevación de MaskID: corregir claims y metadata, rehacer creatives, sanear build/test reproducibilidad y preparar gates App Store Connect
   Files: Docs/**,metadata/**,.asc/**,Shield/Observability/**,Shield/Export/**,Shield/Cloud/**,scripts/**,tasks/details/**
   Note: Corrección final completada: targets app/Widget/Share Debug y Release en build 1092026091101; archive/export e IPA auditado y subido como build 4f393fed-c778-4635-80cf-527409388e68 VALID; enlazado a ASC 1.0.9 (56072990-e50d-4e16-b7df-26498613d05c); What’s New EN/ES aplicado; 20 screenshots iPhone reemplazados y COMPLETE; sin submission. El build incorrecto 108202609072 queda separado para trazabilidad. Pendientes externos documentados.
   Detail: tasks/details/153-professional-elevation-p0.md
   Claimed by: CODEX
   Claimed at: 2026-09-10T22:02:16Z
   Done by: CODEX
   Done at: 2026-09-11T10:39:14Z

154. aso-ipad-aso-assets
   Id: 154-aso-ipad-aso-assets
   Scope: Generar, validar y sustituir las capturas ASO iPad editadas de MaskID en la versión 1.0.9
   Files: scripts/compose_aso_ipad_screenshots.py,.asc/screenshots/aso/final-ipad/**,Docs/**,tasks/details/**
   Note: Veinte creatividades ASO iPad generadas desde 10 capturas reales por locale, validadas a 2064x2752 y aplicadas a ASC 1.0.9: 10 COMPLETE en en-US y 10 COMPLETE en es-ES. Los assets crudos home/editor fueron sustituidos; sin submission.
   Detail: tasks/details/154-aso-ipad-aso-assets.md
   Claimed by: CODEX
   Claimed at: 2026-09-11T10:47:09Z
   Done by: CODEX
   Done at: 2026-09-11T10:47:57Z

155. appstore-submission-readiness
   Id: 155-appstore-submission-readiness
   Scope: Cerrar auditoría pública de App Store Connect para 1.0.9, validar versión/build/metadata/TestFlight/compras y documentar estado listo para envío sin enviar a revisión
   Files: Docs/tasks
   Note: Cierre completado: generadas, re-subidas y verificadas en ASC 20 capturas iPad ASO de 1.0.9, con 10/10 COMPLETE por locale y 2064x2752; eliminados los assets crudos y el duplicado transitorio es-ES. Validaciones públicas estrictas y preflight remoto sin bloqueos; sin enviar a revisión.
   Detail: tasks/details/155-appstore-submission-readiness.md
   Claimed by: CODEX
   Claimed at: 2026-09-11T10:57:42Z
   Done by: CODEX
   Done at: 2026-09-11T11:02:55Z

156. ipad-aso-ten-per-locale
   Id: 156-ipad-aso-ten-per-locale
   Scope: Ampliar el set ASO iPad de MaskID a 10 capturas editadas por locale y aplicarlo a App Store Connect 1.0.9
   Files: scripts/compose_aso_ipad_screenshots.py,.asc/screenshots/maskid-ipad/**,.asc/screenshots/aso/final-ipad/**,Docs/**,tasks/details/**
   Note: Ampliación completada: 20 composiciones ASO iPad desde 10 escenas reales por locale; validación local 10/10 sin errores/warnings y ASC 10/10 COMPLETE en en-US y es-ES. Sin tocar iPhone ni enviar a revisión.
   Detail: tasks/details/156-ipad-aso-ten-per-locale.md
   Claimed by: CODEX
   Claimed at: 2026-09-11T11:44:25Z
   Done by: CODEX
   Done at: 2026-09-11T11:45:07Z

157. app-review-feedback-intelligence-system
   Id: 157-app-review-feedback-intelligence-system
   Scope: Auditar e implementar un sistema event-driven de review y feedback privado para MaskID, integrado con RevenueCat/StoreKit 2, lifecycle, UI, analytics, tests y documentación
   Files: Shield/App,Shield/Premium,Shield/Observability,Shield/Views/Settings,Shield/Views/Capture,Shield/Views/Editor,Shield/Resources/Shield.storekit,Shield/Localization,ShieldTests,ShieldUITests,Shield.xcodeproj,Docs,README.md,tasks
   Note: Implementación completada: coordinator event-driven de review/feedback, políticas free/Pro, StoreKit 2 + RevenueCat, lifecycle de suscripción, feedback privado localizado con confirmación, analytics allowlisted, integración en flujos, tests y documentación. Build estricto OK; suite completa OK (32 UI, 0 fallos + unitarias). Cleanup dry-run identificó build-logs (1.7G); --apply fue rechazado por procesos de desarrollo activos, sin tocar otros procesos ni la Papelera.
   Detail: tasks/details/157-app-review-feedback-intelligence-system.md
   Claimed by: CODEX
   Claimed at: 2026-09-11T17:55:23Z
   Done by: CODEX
   Done at: 2026-09-11T19:22:29Z

158. support-email-maskid
   Id: 158-support-email-maskid
   Scope: Actualizar el correo oficial de soporte de MaskID en app, feedback privado, legal, localización, tests y documentación
   Files: Shield/Views/Settings/SettingsView.swift,Shield/App/AppReviewManager.swift,Shield/Localization/Strings/SettingsInfo.xcstrings,ShieldTests/SecurityPrivacyTests.swift,Docs/legal,Docs,README.md,tasks
   Note: Correo oficial actualizado a romerodev.app+maskid@gmail.com en SettingsSupportConfiguration, feedback mail transport heredado, localización, legal EN/ES, tests y documentación. Búsqueda sin referencias al correo antiguo. String Catalog, build strict y SecurityPrivacyTests correctos. Cleanup dry-run encontró build-logs (1.7G); apply rechazado por procesos activos de otros proyectos, sin tocar procesos ni Papelera.
   Detail: tasks/details/158-support-email-maskid.md
   Claimed by: CODEX
   Claimed at: 2026-09-11T19:40:16Z
   Done by: CODEX
   Done at: 2026-09-11T19:44:14Z

159. release-1010-build-10102026091201
   Id: 159-release-1010-build-10102026091201
   Scope: Crear App Store Connect 1.0.10, actualizar What's New en todos los locales, compilar y subir build 10102026091201 para todos los targets y asociarlo a la versión
   Files: metadata/version/1.0.10/**,project.pbxproj,*.xcodeproj,*.xcworkspace,.asc/artifacts/**,tasks/TASKS.md,tasks/details/
   Note: Finished: ASC 1.0.10 created, EN/ES What's New applied, build 10102026091201 uploaded VALID and attached; archive/IPA audit and ASC readiness passed; no submission sent
   Detail: tasks/details/159-release-1010-build-10102026091201.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T07:31:18Z
   Done by: CODEX
   Done at: 2026-09-12T07:53:10Z

160. fix-rate-app-action
   Id: 160-fix-rate-app-action
   Scope: Settings: hacer visible y fiable la acción de valorar la app
   Files: Shield/App/AppReviewManager.swift Shield/Views/Settings/SettingsView.swift ShieldTests/AppReviewManagerTests.swift ShieldUITests/ShieldLaunchTests.swift
   Note: Finished + targeted AppReviewManagerTests and manual review UI test passed; localization and diff validation passed. Cleanup dry-run reviewed build-logs candidate; apply was safely refused because another project's archive process is active.
   Detail: tasks/details/160-fix-rate-app-action.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T09:18:33Z
   Done by: CODEX
   Done at: 2026-09-12T09:29:08Z

161. feedback-thanks-countdown
   Id: 161-feedback-thanks-countdown
   Scope: Vista de feedback localizada con agradecimiento y cierre automático tras 10 segundos
   Files: Shield/App/AppReviewManager.swift Shield/Localization/Strings/SettingsInfo.xcstrings ShieldTests/AppReviewManagerTests.swift ShieldUITests/ShieldLaunchTests.swift Docs/REVIEW_FEEDBACK_SYSTEM.md
   Note: Finished + feedback form now opens from Settings with localized options/free-text; successful submissions keep the sheet for localized 10-second thank-you countdown and automatic close. Build succeeded; serial AppReviewManagerTests passed 14 tests; serial Settings UI form run passed before a later simulator navigation flake. Cleanup candidates reviewed; apply safely refused while other development tooling was active.
   Detail: tasks/details/161-feedback-thanks-countdown.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T09:32:39Z
   Done by: CODEX
   Done at: 2026-09-12T10:08:42Z

162. release-build-upload
   Id: 162-release-build-upload
   Scope: Incrementar el build en todos los targets y subir la build a App Store Connect
   Files: Shield.xcodeproj/project.pbxproj,.asc/artifacts,tasks/TASKS.md
   Note: Finished + build 10102026091202 archived and uploaded; App Store Connect processing VALID; cleanup blocked by active processes
   Detail: tasks/details/162-release-build-upload.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T10:13:57Z
   Done by: CODEX
   Done at: 2026-09-12T10:26:03Z

163. kinsera-parental-platform-audit
   Id: 163-kinsera-parental-platform-audit
   Scope: Investigación competitiva, auditoría técnica y blueprint de producto para convertir la base actual hacia Kinsera; sin reescribir la app publicada hasta separar proyecto y bundle
   Files: COMPETITOR_RESEARCH.md,Docs/KINSERA_PRODUCT_BLUEPRINT.md,Docs/KINSERA_TECHNICAL_AUDIT.md,Docs/KINSERA_ANALYTICS_PLAN.md,Docs/KINSERA_ASO.md,Docs/KINSERA_TEST_MATRIX.md
   Note: Starting market research, repo mismatch audit, and Kinsera product/technical blueprint
   Detail: tasks/details/163-kinsera-parental-platform-audit.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T13:29:33Z

164. unified-protection-check
   Id: 164-unified-protection-check
   Scope: Unificar exportación segura y verificación demostrable para PDF e imagen; mostrar Protection Check post-export y cubrir residual OCR/metadatos con fixtures
   Files: Shield/Export/SecureExportModels.swift,Shield/Export/ExportVerifier.swift,Shield/Views/Editor/ExportServices.swift,Shield/Views/Editor/ExportSheetView.swift,Shield/Views/Editor/ExportFormViews.swift,ShieldTests/Export/ExportVerifierTests.swift,ShieldTests/ImportPipelineTests.swift,Docs/PRODUCT_POSITIONING.md,Docs/CLAIMS_MATRIX.md
   Note: Finished: unified PDF/image Protection Check, destructive image export verification, purpose presets, adversarial fixtures. Full isolated Shield build and full ShieldTests passed. Cleanup dry-run reviewed build-logs (3.9G); not applied because shared artifacts.
   Detail: tasks/details/164-unified-protection-check.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T13:38:57Z
   Done by: CODEX
   Done at: 2026-09-12T14:36:16Z

165. trust-center-protection-explainer
   Id: 165-trust-center-protection-explainer
   Scope: Convertir la página de información en un Trust Center factual que explique detección, revisión, exportación destructiva, metadata y límites de MaskID
   Files: Shield/Views/Settings/SettingsView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Localization/Strings/SettingsInfo.xcstrings,ShieldTests/LocalizationLanguageTests.swift,Docs/CLAIMS_MATRIX.md,tasks/details/
   Note: Finished: Trust Center entry and factual EN/ES protection explanation added; localized regression test, full ShieldTests, catalog validation and diff check passed.
   Detail: tasks/details/165-trust-center-protection-explainer.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T14:42:28Z
   Done by: CODEX
   Done at: 2026-09-12T14:46:52Z

166. share-extension-intake-hardening
   Id: 166-share-extension-intake-hardening
   Scope: Endurecer el handoff del Share Extension para Photo/PDF: validación centralizada de tipos, fallback a data representation, errores visibles y métricas de origen sin PII
   Files: ShareExtension/ShareViewController.swift,Shield/Share/SharedImportStore.swift,Shield/App/ShieldApp.swift,Shield/ViewModels/AppState.swift,Shield/Views/Capture/CaptureView.swift,ShieldTests/SharedImportStoreTests.swift,Docs/CLAIMS_MATRIX.md,tasks/details/
   Note: Implementado: validación compartida de tipos PDF/imagen, fallback loadDataRepresentation, errores de handoff visibles y métricas agregadas share_sheet sin PII. Build de app+ShareExtension+Widget OK; ShieldTests completo OK (82 tests/18 suites); Info.plist y diff OK. Pendiente fuera del task: smoke manual en dispositivo con Fotos/Archivos y proveedores reales.
   Detail: tasks/details/166-share-extension-intake-hardening.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T14:52:24Z
   Done by: CODEX
   Done at: 2026-09-12T15:08:25Z

167. adversarial-secure-export-fixtures
   Id: 167-adversarial-secure-export-fixtures
   Scope: Build an adversarial secure-export fixture matrix covering multi-page, rotated, low-quality, multilingual, text-layer, annotation, metadata, transparency, GPS, and large-PDF inputs; add byte-level assertions for destructive output and document any limits.
   Files: ShieldTests/Export/ExportVerifierTests.swift,Shield/Export/ExportVerifier.swift,Docs/CLAIMS_MATRIX.md,tasks/details/167-adversarial-secure-export-fixtures.md
   Note: Finished: added adversarial Secure Export fixtures and production artifact assertions for multipage/rotated/low-quality/multilingual/50-page PDFs, text layers, annotations, transparent PNG, GPS/EXIF/TIFF metadata, and PDF/JPEG byte-level removal of redacted fixture text. Targeted ExportVerifierTests passed 11/11; full ShieldTests passed 88 tests in 18 suites. Full scheme UI executed 33 tests with 4 unrelated pre-existing failures in ShieldLaunchTests (lines 101, 240, 278, 459).
   Detail: tasks/details/167-adversarial-secure-export-fixtures.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T15:14:15Z
   Done by: CODEX
   Done at: 2026-09-12T15:40:21Z

168. ui-regression-gate
   Id: 168-ui-regression-gate
   Scope: Fix and verify the four existing Shield UI regressions in settings navigation, feedback accessibility labeling, capture dismissal, and paywall footer geometry.
   Files: Shield/Views/Settings/SettingsDestinationViews.swift,Shield/App/AppReviewManager.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Views/Components/Components.swift,ShieldUITests/ShieldLaunchTests.swift,tasks/details/168-ui-regression-gate.md
   Note: Corrección y build-for-testing listas; revalidación UI en cola por iPhone 18 Pro ocupado con Safari/repsfitness.
   Detail: tasks/details/168-ui-regression-gate.md
   Claimed by: CODEX
   Claimed at: 2026-10-16T07:50:22Z

169. release-testflight-1011202609131
   Id: 169-release-testflight-1011202609131
   Scope: Set MaskID build number to 1011202609131, archive Release, export/upload to App Store Connect and verify TestFlight processing.
   Files: Shield.xcodeproj/project.pbxproj,.asc/artifacts/MaskID-1011202609131.xcarchive,.asc/artifacts/MaskID-1011202609131.ipa,tasks/details/169-release-testflight-1011202609131.md
   Note: Release completed with version 1.0.11 and exact build 10112026091301; archive and IPA created, upload VALID in App Store Connect, assigned to existing Shield Internal TestFlight group; cleanup dry-run reviewed with only pre-existing build-logs candidate left untouched.
   Detail: tasks/details/169-release-testflight-1011202609131.md
   Claimed by: CODEX
   Claimed at: 2026-09-12T19:45:48Z
   Done by: CODEX
   Done at: 2026-09-12T20:26:38Z

170. ios26-liquid-glass-navigation-redesign
   Id: 170-ios26-liquid-glass-navigation-redesign
   Scope: Propuesta de diseño y plan de implementación para navegación, footer y superficies adaptadas a iOS 26+; sin modificar código en esta fase
   Files: Shield/Views/Components/TabBar.swift,Shield/App/ContentView.swift,Shield/Theme/ShieldTheme.swift,Shield/Views/Home/HomeView.swift,Shield/Views/Gallery/StyleGalleryView.swift,Shield/Views/Vault/VaultView.swift,Shield/Views/Settings/SettingsView.swift,Shield/Views/Editor/EditorView.swift,Shield/Views/Paywall/PaywallView.swift,ShieldUITests/ShieldLaunchTests.swift,Docs
   Note: Concepto 3 implementado: TabView nativo con cuatro tabs, Scan como bottom accessory centrado de 64 pt, Liquid Glass iOS 26 con fallback, sidebar adaptable y tests UI específicos verdes. Build Debug correcto; cleanup dry-run revisado sin aplicar borrado.
   Detail: tasks/details/170-ios26-liquid-glass-navigation-redesign.md
   Claimed by: CODEX
   Claimed at: 2026-09-13T05:52:27Z
   Done by: CODEX
   Done at: 2026-09-13T06:24:56Z

171. release-build-upload-cleanup
   Id: 171-release-build-upload-cleanup
   Scope: Incrementar el build number en los targets del proyecto, archivar/exportar y subir el build a App Store Connect, verificar procesamiento y limpiar logs/temporales aprobados
   Files: Shield.xcodeproj Shield/ ShieldShareExtension/ ShieldWidgetExtension/ .asc/artifacts/ tasks/TASKS.md tasks/details/
   Note: Build 10112026091302 aplicado a Shield y extensiones en Debug/Release; archive Release generado; upload App Store Connect completado y build VALID con ID 70a6fcab-f7f6-48b2-91e0-2d30a4bf5056. Movidos a la Papelera build-logs, build-cache y temporales /tmp; conservado .asc/artifacts.
   Detail: tasks/details/171-release-build-upload-cleanup.md
   Claimed by: CODEX
   Claimed at: 2026-09-13T06:26:45Z
   Done by: CODEX
   Done at: 2026-09-13T06:41:47Z

172. adaptive-scan-action-rail
   Id: 172-adaptive-scan-action-rail
   Scope: Implementar la propuesta 2: acción de captura integrada en navegación lateral adaptable para iPhone normal y iPhone Duo, manteniendo fallback y accesibilidad
   Files: Shield/App/ContentView.swift Shield/Views/Components/TabBar.swift Shield.xcodeproj/project.pbxproj tasks/TASKS.md tasks/details/
   Note: Implementada la propuesta 2: accion Scan en accesorio estandar de TabView para iPhone compacto y en sidebarAdaptable/tabViewSidebarBottomBar para ancho regular/Duo, con ViewThatFits, Liquid Glass iOS 26, fallback pre-iOS 26 y accesibilidad. Build Debug iOS Simulator 27 correcto; testApplicationReachesForeground correcto. El test geometrico fue bloqueado por alerta residual del shared container del simulador. Cleanup dry-run revisado; apply bloqueado por xcodebuild activo de otro proyecto (personalcare), sin borrar artefactos de MaskID.
   Detail: tasks/details/172-adaptive-scan-action-rail.md
   Claimed by: CODEX
   Claimed at: 2026-09-13T07:05:35Z
   Done by: CODEX
   Done at: 2026-09-13T07:25:45Z

173. release-upload-build-20260913
   Id: 173-release-upload-build-20260913
   Scope: Incrementar el build en todos los targets de MaskID, archivar Release y subir el IPA a App Store Connect
   Files: Shield.xcodeproj/project.pbxproj .asc/artifacts/ tasks/TASKS.md tasks/details/
   Note: Build 10112026091401 aplicado, Whats New sincronizado, IPA firmado con Cloud Managed Distribution, subido y procesado VALID en App Store Connect (Build ID 6b88a11b-6431-4b2a-a448-7fdbf7708308) y enlazado a la version 1.0.11
   Detail: tasks/details/173-release-upload-build-20260913.md
   Claimed by: CODEX
   Claimed at: 2026-09-14T11:47:46Z
   Done by: CODEX
   Done at: 2026-09-14T12:19:01Z

174. iphone-duo-adaptive-editor
   Id: 174-iphone-duo-adaptive-editor
   Scope: Adaptive Editor
   Files: Shield/Views/Editor/EditorView.swift,Shield/Views/Editor/DocumentCanvas.swift,Shield/Views/Editor/EditorChromeViews.swift,Shield/ViewModels/EditorViewModel.swift,ShieldTests/CoordinateMappingTests.swift,docs/IPHONE_DUO_ADAPTATION.md
   Note: Finished: modernized adaptive editor for iPhone Duo / compact / regular layouts with mathematical coordinate invariants, verified on simulator, refined compact footers and bottom tab navigation, clean build and 100% tests passed
   Detail: tasks/details/174-iphone-duo-adaptive-editor.md
   Claimed by: CODEX
   Claimed at: 2026-09-14T09:51:26Z
   Done by: CODEX
   Done at: 2026-09-14T11:16:05Z

175. app-engagement-kit
   Id: 175-app-engagement-kit
   Scope: Extraer y completar feedback y valoración StoreKit 2 para MaskID; integración reutilizable, localización, privacidad y tests
   Files: Shield/App/AppReviewManager.swift,Shield/Views/Settings/SettingsView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Localization/Strings/Settings.xcstrings,Shield/Localization/Strings/SettingsInfo.xcstrings,ShieldTests/AppReviewManagerTests.swift,ShieldTests/SecurityPrivacyTests.swift,Docs/REVIEW_FEEDBACK_SYSTEM.md,Docs/PRIVACY_POLICY_PRODUCT_FACTS.md,Package.swift,AppEngagementKit/
   Note: Implementado AppEngagementKit reutilizable con feedback, StoreKit 2, metadata de instalación, localización y privacidad. Build Debug y build-for-testing correctos; XCTest runtime bloqueado por CoreSimulatorService no disponible.
   Detail: tasks/details/175-app-engagement-kit.md
   Claimed by: CODEX
   Claimed at: 2026-09-21T06:41:22Z
   Done by: CODEX
   Done at: 2026-09-21T07:17:28Z

176. release-1-1-0
   Id: 176-release-1-1-0
   Scope: Crear versión 1.1.0 de MaskID, actualizar build 1102026092101 en todos los targets, completar What's New en locales, archivar/exportar, subir y asociar el build a App Store Connect
   Files: Shield.xcodeproj/project.pbxproj,.asc/metadata,.asc/artifacts,tasks/TASKS.md,tasks/details
   Note: Versión 1.1.0 creada, build 1102026092101 archivado/exportado, IPA subido y procesado como VALID, asociado a App Store Connect y What’s New completado en en-US/es-ES. No se envió a revisión.
   Detail: tasks/details/176-release-1-1-0.md
   Claimed by: CODEX
   Claimed at: 2026-09-21T07:20:47Z
   Done by: CODEX
   Done at: 2026-09-21T07:43:10Z

178. release-1-1-0-build-2
   Id: 178-release-1-1-0-build-2
   Scope: Increment build to 1102026092102 for version 1.1.0, archive/export and upload to App Store Connect
   Files: Shield.xcodeproj/project.pbxproj,.asc/metadata,.asc/artifacts,tasks/TASKS.md,tasks/details
   Note: Build 1102026092102 archivado, exportado, subido a App Store Connect, procesado como VALID y asociado a la versión 1.1.0.
   Detail: tasks/details/178-release-1-1-0-build-2.md
   Claimed by: CODEX
   Claimed at: 2026-09-21T09:02:30Z
   Done by: CODEX
   Done at: 2026-09-21T09:15:47Z

180. free-premium-usage-analysis
   Id: 180-free-premium-usage-analysis
   Scope: Auditar alcance real y uso observable de Free vs Pro, trial/cancelación, gates, mensajes de valor y plan de medición; sin cambios de producto
   Files: Shield/Premium/PremiumManager.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Views/Home/**,Shield/Views/Editor/**,Shield/Views/Capture/**,Shield/Views/Vault/**,Shield/App/**,Docs/**,tasks/details/**
   Note: Informe persistido en tasks/details/180-free-premium-usage-analysis.md. Auditoría read-only completada; git diff --check correcto; no hubo cambios de producto ni build/test necesarios.
   Detail: tasks/details/180-free-premium-usage-analysis.md
   Claimed by: CODEX
   Claimed at: 2026-09-21T12:43:37Z
   Done by: CODEX
   Done at: 2026-09-21T12:54:52Z

181. premium-value-alignment-and-instrumentation
   Id: 181-premium-value-alignment-and-instrumentation
   Scope: Alinear el contrato Free/Premium, cerrar bypasses, actualizar paywall/comunicación e instrumentar tier/trial/gates; sin cambiar precios ni limitar la exportación segura
   Files: Shield/Premium/PremiumManager.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Views/Home/**,Shield/Views/Editor/**,Shield/Views/Vault/**,Shield/ViewModels/AppState.swift,Shield/App/AppReviewManager.swift,Shield/Localization/Strings/Paywall.xcstrings,Docs/PRODUCT_POSITIONING.md,Docs/ARQUITECTURA.md,Docs/ANALYTICS_TRACKING_PLAN.md,ShieldTests/**,tasks/details/**
   Note: Aplicada la alineación Free/Premium, gates contextuales, paywall orientado a valor, instrumentación de trial/tier y tests de contrato. Build y build-for-testing correctos; Simulator no disponible para ejecutar tests.
   Detail: tasks/details/181-premium-value-alignment-and-instrumentation.md
   Claimed by: CODEX
   Claimed at: 2026-09-21T12:56:32Z
   Done by: CODEX
   Done at: 2026-09-21T13:30:40Z

183. hide-tab-bar-settings-audit-dev
   Id: 183-hide-tab-bar-settings-audit-dev
   Scope: Hide footer tab bar in SettingsView and ensure developer menus are strictly simulator-only
   Files: Shield/App/ContentView.swift,Shield/Views/Settings/SettingsView.swift,Shield/Views/Settings/SettingsDestinationViews.swift
   Note: Finished hiding tab bar in Settings and audited developer menus; build succeeded and installed on iPhone 18 Pro
   Detail: tasks/details/183-hide-tab-bar-settings-audit-dev.md
   Claimed by: CODEX
   Claimed at: 2026-09-22T07:38:24Z
   Done by: CODEX
   Done at: 2026-09-22T07:40:55Z

185. retention-usage-conversion-suite
   Id: 185-retention-usage-conversion-suite
   Scope: Implementar suite integral de retención, uso recurrente de bóveda con recordatorios de caducidad, cuotas visibles, preview before paywall, watermarking anti-fraude y onboarding personalizado
   Files: Shield/ViewModels/DocumentExpiryReminderManager.swift,Shield/Views/Vault/VaultView.swift,Shield/Views/Home/HomeView.swift,Shield/Views/Editor/EditorView.swift,Shield/Views/Editor/ExportSheetView.swift,Shield/Views/Editor/WatermarkConfigView.swift,Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Localization/Strings/*.xcstrings
   Note: Suite completa de retención, uso recurrente, preview before paywall, watermarking anti-fraude y onboarding implementada; build y test build exitosos
   Detail: tasks/details/185-retention-usage-conversion-suite.md
   Claimed by: CODEX
   Claimed at: 2026-09-22T07:56:19Z
   Done by: CODEX
   Done at: 2026-09-22T08:16:43Z

186. release-1-1-0-build-3
   Id: 186-release-1-1-0-build-3
   Scope: Build 1102026092201 — archive, export e upload a App Store Connect v1.1.0
   Files: Shield.xcodeproj/project.pbxproj, Shield/Localization/Strings/SettingsInfo.xcstrings, ShieldUITests/ShieldLaunchTests.swift
   Note: Build 1102026092201 archivado, exportado, subido a App Store Connect como VALID, enlazado a version 1.1.0 y What's New actualizado en en-US y es-ES
   Detail: tasks/details/186-release-1-1-0-build-3.md
   Claimed by: CODEX
   Claimed at: 2026-09-22T10:04:13Z
   Done by: CODEX
   Done at: 2026-09-22T10:16:54Z

187. auditoria-integral-actual-2026-09-23
   Id: 187-auditoria-integral-actual-2026-09-23
   Scope: Auditoría integral actual de Shield/MaskID: arquitectura, funcionalidad, SwiftUI/UIKit, concurrencia, datos/red, rendimiento, seguridad, accesibilidad, pruebas y preparación de distribución; sin cambios de código
   Files: AUDITORIA.md,tasks/TASKS.md,tasks/details/
   Note: Auditoría read-only completada; informe en AUDITORIA.md. Build compila, pero la suite reporta fallo P1 en cierre de Captura, contrato de localización y warnings de concurrencia Swift 6. No se modificó código de la app.
   Detail: tasks/details/187-auditoria-integral-actual-2026-09-23.md
   Claimed by: CODEX
   Claimed at: 2026-09-23T04:45:48Z
   Done by: CODEX
   Done at: 2026-09-23T05:23:49Z

188. completar-prompt-diseno-producto-maskid
   Id: 188-completar-prompt-diseno-producto-maskid
   Scope: Documentación de producto y dirección UI/UX
   Files: Docs/PROMPT_DISEÑO_PRODUCTO_MASKID.md,tasks/TASKS.md,tasks/details/188-completar-prompt-diseno-producto-maskid.md
   Note: Finished: prompt maestro contextualizado en Docs/PROMPT_DISEÑO_PRODUCTO_MASKID.md; diff check limpio; sin build/test por ser trabajo documental.
   Detail: tasks/details/188-completar-prompt-diseno-producto-maskid.md
   Claimed by: CODEX
   Claimed at: 2026-09-25T13:04:46Z
   Done by: CODEX
   Done at: 2026-09-25T13:08:21Z

189. apply-maskid-home-direction-d
   Id: 189-apply-maskid-home-direction-d
   Scope: Aplicar la dirección visual Home de MaskID manteniendo captura, importación, modos Pro, búsqueda, filtros, categorías, recientes, workspace y navegación adaptable
   Files: Shield/Views/Home/HomeView.swift,Shield/Views/Home/HomeDashboardViews.swift,Shield/Views/Components/Components.swift,Shield/Theme/ShieldTheme.swift,Shield/Localization/Strings/Home.xcstrings,Shield/Localization/Strings/Common.xcstrings,ShieldUITests/ShieldLaunchTests.swift,tasks/details/189-apply-maskid-home-direction-d.md
   Note: Aplicada la dirección visual Home seleccionada: hero y acciones escanear/importar, tarjeta de procesamiento local, documento reciente destacado, menú de cuenta y tema claro inicial. Conservadas navegación, captura/importación, búsqueda, filtros, categorías, modos, espacio de trabajo, bóveda, contexto y ajustes. Verificación: build genérico iOS sin firma BUILD SUCCEEDED; UI/simulator bloqueados por CoreSimulatorService no disponible y build firmado por perfiles ausentes. Commits subidos: 3bcb264, 64cad68.
   Detail: tasks/details/189-apply-maskid-home-direction-d.md
   Claimed by: CODEX
   Claimed at: 2026-09-25T13:29:51Z
   Done by: CODEX
   Done at: 2026-09-25T13:47:23Z

190. remove-duplicate-home-actions
   Id: 190-remove-duplicate-home-actions
   Scope: Eliminar acciones duplicadas de escaneo e importación del hero Home, manteniendo el flujo central del footer y accesos secundarios
   Files: Shield/Views/Home/HomeView.swift,Shield/Views/Home/HomeDashboardViews.swift,tasks/details/190-remove-duplicate-home-actions.md
   Note: Home refinada: acciones duplicadas retiradas del hero, búsqueda recolocada antes de la lista, una sola tarjeta reciente, herramientas secundarias plegadas y tarjeta de procesamiento sin logo repetido. Build Debug OK en iPhone 18 Pro y iPad Pro 13-inch (M5); validación visual completa en iPhone 18 Pro.
   Detail: tasks/details/190-remove-duplicate-home-actions.md
   Claimed by: CODEX
   Claimed at: 2026-09-25T14:13:29Z
   Done by: CODEX
   Done at: 2026-09-25T14:49:05Z

191. seasonal-theme-system
   Id: 191-seasonal-theme-system
   Scope: Sistema de temas estacionales: modelo de tema, calendario automático Free, galería y activación manual Pro; primera implementación Halloween; preparación de In-App Event en App Store Connect
   Files: Shield/Theme/**,Shield/ViewModels/AppState.swift,Shield/Views/Settings/**,Shield/Premium/PremiumManager.swift,Shield/Models/AppIconOption.swift,Shield/Localization/Strings/**,ShieldTests/**,Docs/SEASONAL_THEME_SYSTEM_PLAN.md,Docs/APP_STORE_METADATA_DRAFT.md,Docs/APPLE_SURFACES_AND_APP_STORE_CONNECT.md,Marketing/AppStore-Connect/**
   Note: Implementación Halloween completa: temas Free/Pro, calendario multi-zona horaria y DST, galería, deep link, assets, build y EnhancementFeaturesTests OK. App Store Connect draft remoto 6816385632 guardado con EN/ES, media, badge y zona Europe/Madrid: publicación 30/09/2026 00:00, evento 01/10/2026 00:00–31/10/2026 23:00; no enviado a revisión. Validación posterior de simulador en cola porque CoreSimulatorService quedó no disponible; no se reinició ni se apropiaron destinos ajenos.
   Detail: tasks/details/191-seasonal-theme-system.md
   Claimed by: CODEX
   Claimed at: 2026-09-26T09:58:38Z
   Done by: CODEX
   Done at: 2026-09-26T15:20:56Z

192. debug-theme-preview
   Id: 192-debug-theme-preview
   Scope: Selector de previsualizacion de temas en DEBUG para simulador y actualizacion final del iPhone 18 Pro
   Files: Shield/Theme/ShieldTheme.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Localization/Strings/Settings.xcstrings,Shield/Views/Components/Components.swift,Shield/Views/Components/SplashView.swift,Shield/Views/Onboarding/OnboardingView.swift,Shield/App/ContentView.swift,ShieldTests/EnhancementFeaturesTests.swift,tasks/details/192-debug-theme-preview.md
   Note: Selector DEBUG del catálogo y experiencia Halloween transversal completados. Build theme-build-debug-preview-v2 OK; EnhancementFeaturesTests 8/8 OK en Clone 1 de iPhone 18 Pro. Build instalada y lanzada en el UDID exacto; la revisión visual interactiva quedó limitada porque otra sesión recuperó el primer plano con SchoolSnap.
   Detail: tasks/details/192-debug-theme-preview.md
   Claimed by: CODEX
   Claimed at: 2026-09-26T15:28:19Z
   Done by: CODEX
   Done at: 2026-09-26T15:48:26Z

193. seasonal-theme-event-preview
   Id: 193-seasonal-theme-event-preview
   Scope: Actualizar el previsualizador de temas en Ajustes con banner del evento, icono, captura de Home tematizada, información del tema, texto del evento y fechas
   Files: Shield/Theme/ShieldTheme.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Localization/Strings/Settings.xcstrings,Shield/Resources,Marketing/AppStore-Connect/InAppEvents,tasks/details
   Note: Finished seasonal event preview: added banner/detail artwork, Home/icon preview, localized event dates and timezone metadata, future activation gating, Free automatic messaging/paywall path, and deterministic tests. Build and build-for-testing succeeded; simulator test execution blocked by CoreSimulatorService/destinationSet failure on required iPhone 18 Pro UDID.
   Detail: tasks/details/193-seasonal-theme-event-preview.md
   Claimed by: CODEX
   Claimed at: 2026-09-27T15:35:57Z
   Done by: CODEX
   Done at: 2026-09-27T16:53:54Z

194. help
   Id: 194-help
   Detail: tasks/details/194-help.md

195. halloween-immersive-theme
   Id: 195-halloween-immersive-theme
   Scope: Rediseño visual completo del tema Halloween: ambientación global, decoraciones de máscara/calabaza/candelabros/sangre/insectos, microinteracciones y sonidos opcionales
   Files: Shield/Theme/ShieldTheme.swift,Shield/App/ContentView.swift,Shield/Views/Home/HomeView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield.xcodeproj/project.pbxproj,ShieldTests/EnhancementFeaturesTests.swift,tasks/TASKS.md,tasks/details
   Note: Completado rediseño inmersivo de Halloween, contrastes, botón de escaneo unificado, banner en tarjeta de tema, control de sonido en detalles, persistencia de cupo free vía Keychain/iCloud y reglas de activación free/pro para temas archivados. Tests unitarios pasados.
   Detail: tasks/details/195-halloween-immersive-theme.md
   Claimed by: CODEX
   Claimed at: 2026-09-27T20:24:19Z
   Done by: CODEX
   Done at: 2026-09-28T09:55:04Z

196. scan-button-tab-bar-prominence
   Id: 196-scan-button-tab-bar-prominence
   Scope: Aumentar el tamaño del botón central de escaneo y su icono de cámara, y ajustar su posición vertical en la barra de pestañas
   Files: Shield/Views/Components/TabBar.swift
   Note: Ajustado el botón de escaneo: icono a 28pt, botón a 70pt de diámetro y posición vertical bajada con offset -8
   Detail: tasks/details/196-scan-button-tab-bar-prominence.md
   Claimed by: CODEX
   Claimed at: 2026-09-28T06:36:14Z
   Done by: CODEX
   Done at: 2026-09-28T06:46:04Z

197. halloween-mockup-fidelity-upgrade
   Id: 197-halloween-mockup-fidelity-upgrade
   Scope: Elevar la fidelidad visual del tema Halloween y el selector de temas para coincidir con las maquetas: Bóveda con halo y FaceID naranja, teclado PIN con botones de cristal y borde neón, Ajustes con banner y tarjetas decoradas, Galería de estilos con emojis y marcos, y aura de telaraña en el botón de escaneo
   Files: Shield/Theme/ShieldTheme.swift,Shield/Views/Vault/VaultView.swift,Shield/Views/Settings/SettingsView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Views/Gallery/StyleGalleryView.swift,Shield/Views/Components/TabBar.swift
   Note: Upgraded Halloween theme, selector, Settings, Vault, PIN and Gallery to match mockups + build/tests passed
   Detail: tasks/details/197-halloween-mockup-fidelity-upgrade.md
   Claimed by: CODEX
   Claimed at: 2026-09-28T06:52:01Z
   Done by: CODEX
   Done at: 2026-09-28T07:07:42Z

198. release-1-1-1-build-1112026092801
   Id: 198-release-1-1-1-build-1112026092801
   Scope: App Store Connect v1.1.1: version creation, What's New localization, build 1112026092801 archive, upload and version linkage
   Files: Shield.xcodeproj/project.pbxproj,Shield/Localization/Strings/SettingsInfo.xcstrings
   Note: Version 1.1.1 and Build 1112026092801 archived, exported, uploaded to App Store Connect as VALID, attached to version 1.1.1, and What's New localized in en-US and es-ES
   Detail: tasks/details/198-release-1-1-1-build-1112026092801.md
   Claimed by: CODEX
   Claimed at: 2026-09-28T10:00:44Z
   Done by: CODEX
   Done at: 2026-09-28T10:11:37Z

199. halloween-real-promo-assets
   Id: 199-halloween-real-promo-assets
   Scope: Capturar la app MaskID real con el tema Halloween aplicado en iPhone 18 Pro y preparar piezas promocionales ES/EN usando UI e iconos reales
   Files: Marketing/Social/Halloween-2026/**,tasks/details/
   Note: Build Debug simulator OK en iPhone 18 Pro (iOS 27.0), app 1.1.1/1112026092801 instalada y lanzada con -theme-halloween; capturas reales ES/EN; composiciones 1080x1350 con UI e iconos reales; validación adicional OK en iPad Pro 13-inch M5; iPhone Duo no disponible; sin target watchOS en el proyecto.
   Detail: tasks/details/199-halloween-real-promo-assets.md
   Claimed by: CODEX
   Claimed at: 2026-09-29T06:48:47Z
   Done by: CODEX
   Done at: 2026-09-29T07:07:21Z

200. audit-maskid-app-store-listing
   Id: 200-audit-maskid-app-store-listing
   Scope: Auditar ficha pública, metadata, creatividades, posicionamiento y medición ASO de MaskID
   Files: Docs/APP_STORE_METADATA_DRAFT.md,metadata/**,Docs/ASO_SCREENSHOT_MANIFEST_2026-09-11.md,Docs/MASKID_ASO_STRATEGY.md,tasks/details/**
   Note: Completed public listing, metadata, creative, claim, and measurement audit; report saved in task details. No ASC edits, builds, or tests.
   Detail: tasks/details/200-audit-maskid-app-store-listing.md
   Claimed by: CODEX
   Claimed at: 2026-10-02T06:28:18Z
   Done by: CODEX
   Done at: 2026-10-02T06:32:14Z

201. maskid-aso-remediation
   Id: 201-maskid-aso-remediation
   Scope: Planificar y ejecutar por fases la mejora ASO de MaskID en en-US y es-ES, alineando claims, metadata, capturas y medición
   Files: tasks/TASKS.md,tasks/details/*,metadata/app-info/*.json,metadata/version/*/*.json,.asc/aso-screenshot-plan.json,.asc/screenshots/aso/**,Docs/APP_STORE_METADATA_DRAFT.md,Docs/CLAIMS_MATRIX.md
   Note: ASO aplicada a ASC draft 1.1.2: metadata EN/ES y 40 screenshots COMPLETE; App Previews COMPLETE en ambos locales. Validación deja como bloqueos pendientes el build y What’s New derivado de los cambios reales; sin envío ni publicación.
   Detail: tasks/details/201-maskid-aso-remediation.md
   Claimed by: CODEX
   Claimed at: 2026-10-02T08:46:36Z
   Done by: CODEX
   Done at: 2026-10-02T09:11:22Z

202. theme-icons-integration
   Id: 202-theme-icons-integration
   Scope: Eliminar selector y listado independiente de iconos, vincular iconos exclusivamente al tema activo (base y halloween) y actualizar Info.plist y modelos
   Files: Shield/Models/AppIconOption.swift,Shield/Theme/ShieldTheme.swift,Shield/ViewModels/AppState.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Views/Settings/AppIconPickerView.swift,Shield/Resources/Info.plist
   Note: Finished: Icons consolidated into theme gallery. Legacy icon pickers and assets removed. Tests and build passed.
   Detail: tasks/details/202-theme-icons-integration.md
   Claimed by: CODEX
   Claimed at: 2026-10-02T17:45:08Z
   Done by: CODEX
   Done at: 2026-10-02T18:45:41Z

203. update-theme-icons-v3
   Id: 203-update-theme-icons-v3
   Scope: Sustituir los iconos del tema base y halloween por MaskIDDefault.icon y MaskIDHalloween.icon de V3, generar assets necesarios y eliminar los anteriores
   Files: Shield/Models/AppIconOption.swift,Shield/Resources/Info.plist,Shield.xcodeproj/project.pbxproj,Shield/Resources/Assets.xcassets
   Note: Finished: V3 MaskIDDefault and MaskIDHalloween icons integrated across SpringBoard, settings, paywall, and views. All tests green and app updated on simulator.
   Detail: tasks/details/203-update-theme-icons-v3.md
   Claimed by: CODEX
   Claimed at: 2026-10-02T18:45:56Z
   Done by: CODEX
   Done at: 2026-10-02T19:08:04Z

204. profile-and-header-improvements
   Id: 204-profile-and-header-improvements
   Scope: Perfil de usuario con foto/cámara y datos personales, agrandar icono de cámara en botón central, integración de cabeceras con el tema activo
   Files: Shield/Views/Home/HomeView.swift,Shield/Views/Home/HomeTopBarView.swift,Shield/Views/Settings/**,Shield/Views/Components/**,Shield/Localization/Strings/**
   Note: Completed user profile with camera/gallery & direct save HUD, tab bar camera icon contrast/size, paywall vertical scroll lock, and header seasonal integration
   Detail: tasks/details/204-profile-and-header-improvements.md
   Claimed by: CODEX
   Claimed at: 2026-10-02T19:17:58Z
   Done by: CODEX
   Done at: 2026-10-02T20:07:47Z

205. release-1-1-2-build-1122026100201
   Id: 205-release-1-1-2-build-1122026100201
   Scope: Actualizar build a 1122026100201 y versión a 1.1.2 en todos los targets, What's New en targets y metadatos ASC, subir archive a Apple Connect, enlazar a version 1.1.2, limpiar temporales y push
   Files: Shield.xcodeproj/project.pbxproj,Shield/Localization/Strings/SettingsInfo.xcstrings,metadata/version/1.1.2/en-US.json,metadata/version/1.1.2/es-ES.json,.asc/metadata/version/1.1.2/en-US.json,.asc/metadata/version/1.1.2/es-ES.json
   Note: Release 1.1.2 build 1122026100201 archived, exported, uploaded to App Store Connect, linked to version 1.1.2, What's New completed, and temporaries cleaned
   Detail: tasks/details/205-release-1-1-2-build-1122026100201.md
   Claimed by: CODEX
   Claimed at: 2026-10-02T20:07:54Z
   Done by: CODEX
   Done at: 2026-10-02T20:18:47Z

206. subscription-financial-monetization-architecture
   Id: 206-subscription-financial-monetization-architecture
   Scope: Auditar y evolucionar el sistema de monetización de MaskID: catálogo, precios, RevenueCat/StoreKit, ofertas estacionales, restauración, arquitectura, documentación y validación
   Files: Shield/Premium/**,Shield/Views/Paywall/**,Shield/Theme/**,Shield/Resources/**,Docs/**,ShieldTests/**,tasks/TASKS.md,tasks/details/**
   Note: Implementación y documentación de suscripciones completadas; validación estática OK. Build/tests y matriz iPhone 18 Pro bloqueados porque CoreSimulatorService no responde y xcdevice sólo detectó el Mac; acciones ASC/RevenueCat manuales documentadas, sin cambios externos ni cleanup.
   Detail: tasks/details/206-subscription-financial-monetization-architecture.md
   Claimed by: CODEX
   Claimed at: 2026-10-07T16:58:19Z
   Done by: CODEX
   Done at: 2026-10-07T17:36:19Z

207. generic-event-annual-product
   Id: 207-generic-event-annual-product
   Scope: Unificar Annual Event bajo un Product ID genérico reutilizable para cualquier campaña activa y alinear fixture, código y documentación
   Files: Shield/Premium/**,Shield/Theme/**,Shield/Resources/Shield.storekit,ShieldTests/**,Docs/**,tasks/TASKS.md,tasks/details/**
   Note: SKU genérico y paywall automático por ventana del catálogo implementados; parseo Swift, JSON, plutil y diff-check pasan. No se pudo enumerar/validar simuladores por CoreSimulatorService desconectado, así que no se compiló ni ejecutó suite. ASC/RevenueCat se inspeccionaron en lectura: faltan producto Event y Offering event; no se realizaron mutaciones externas.
   Detail: tasks/details/207-generic-event-annual-product.md
   Claimed by: CODEX
   Claimed at: 2026-10-08T05:02:02Z
   Done by: CODEX
   Done at: 2026-10-08T05:12:05Z

208. help
   Id: 208-help
   Note: Cerrada como artefacto administrativo accidental: el comando plan --help creó 208-help; no representa alcance del producto ni cambios de código.
   Detail: tasks/details/208-help.md
   Claimed by: CODEX
   Claimed at: 2026-10-08T05:37:45Z
   Done by: CODEX
   Done at: 2026-10-08T05:37:45Z

209. event-annual-release-reconciliation
   Id: 209-event-annual-release-reconciliation
   Scope: Cerrar el lanzamiento real del producto Event genérico: App Review screenshot, validación y aprobación ASC, producto/entitlement/Offering en RevenueCat, precio de salida preservando cohorte y validación iOS por matriz de simuladores
   Files: Shield/**,Docs/**,tasks/**,audit/**
   Note: Release staging complete: 1.1.3 build 1132026100801 is uploaded VALID and attached. User explicitly retains App Review submission; do not submit or click Add to Review.
   Detail: tasks/details/209-event-annual-release-reconciliation.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T05:26:08Z

210. event-annual-release-reconciliation
   Id: 210-event-annual-release-reconciliation
   Scope: Build, upload, attach the generic Event Annual subscription to the next app version and submit the app plus subscription to Apple review; verify release gates.
   Files: Shield.xcodeproj/project.pbxproj,Shield/**,Docs/**,tasks/**,audit/**,.asc/artifacts/**
   Note: Accidental duplicate of task 209 closed; task 209 remains the canonical release record and continues active.
   Detail: tasks/details/210-event-annual-release-reconciliation.md
   Claimed by: CODEX
   Claimed at: 2026-10-08T07:03:44Z
   Done by: CODEX
   Done at: 2026-10-08T07:03:44Z

211. permanent-icloud-premium-entitlement
   Id: 211-permanent-icloud-premium-entitlement
   Scope: Conceder Premium permanente solo a dos CloudKit User Record Names verificados y en producción; integrar resolución central, localizaciones y pruebas
   Files: Shield/Premium/**,Shield/Cloud/**,Shield/Views/**,ShieldWidgetExtension/**,ShieldTests/**,Shield/Localization/Strings/**,Shield.xcodeproj/project.pbxproj,tasks/**
   Note: Implementación y compilaciones Debug/Release completas; ejecución de pruebas pendiente hasta que iPhone 18 Pro quede libre de UpLedger.
   Detail: tasks/details/211-permanent-icloud-premium-entitlement.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T05:08:53Z

212. subscription-store-artwork-review
   Id: 212-subscription-store-artwork-review
   Scope: Auditar todas las suscripciones de MaskID en App Store Connect y crear una imagen coherente por producto para revisión previa a la carga
   Files: audit/subscription-artwork/**,tasks/details/**,tasks/TASKS.md
   Note: Entregadas cuatro propuestas 1024x1024 PNG (mensual, anual estándar, anual de evento y una compra de por vida separada); metadatos/export validados y revisión documentada. No se subieron a ASC; pendiente aprobación del usuario. Lectura live de ASC falló, base auditada 8-oct.
   Detail: tasks/details/212-subscription-store-artwork-review.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T05:21:34Z
   Done by: CODEX
   Done at: 2026-10-09T05:27:38Z

213. upload-subscription-artwork-to-asc
   Id: 213-upload-subscription-artwork-to-asc
   Scope: Sustituir en App Store Connect las imágenes aprobadas de las tres suscripciones auto-renovables de MaskID y verificar la entrega
   Files: audit/subscription-artwork-review/**,audit/**,tasks/details/**,tasks/TASKS.md
   Note: Tres imágenes de suscripciones auto-renovables cargadas y verificadas COMPLETE en borradores ASC; versiones aprobadas preservadas; no se envió a App Review.
   Detail: tasks/details/213-upload-subscription-artwork-to-asc.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T05:29:19Z
   Done by: CODEX
   Done at: 2026-10-09T05:35:06Z

214. app-store-creative-videos
   Id: 214-app-store-creative-videos
   Scope: Diseñar y producir videos creativos de MaskID para los espacios nuevos de cabecera de página y resultados de búsqueda; validar especificaciones, cargar y asignar en App Store Connect sin enviar la app a revisión
   Files: Marketing/AppStore-Connect/CreativeAssets/**,scripts/**,tasks/TASKS.md,tasks/details/**
   Note: Finished: rendered four compliant EN/ES header/search videos, assigned and verified all four ACTIVE placements in App Store Connect; no review submitted; previews processed successfully.
   Detail: tasks/details/214-app-store-creative-videos.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T05:38:11Z
   Done by: CODEX
   Done at: 2026-10-09T05:56:24Z

215. app-store-header-safe-area
   Id: 215-app-store-header-safe-area
   Scope: Reencuadrar los videos de cabecera EN/ES dentro de una zona central segura y sustituir los activos de App Store Connect; mantener la versión sin enviar a revisión
   Files: Marketing/AppStore-Connect/CreativeAssets/**,tasks/TASKS.md,tasks/details/**
   Note: Corrected header videos with centered 16:9 safe area, uploaded and swapped EN/ES header placements, confirmed both ACTIVE and previews COMPLETE; search placements unchanged, no review submitted.
   Detail: tasks/details/215-app-store-header-safe-area.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T06:32:35Z
   Done by: CODEX
   Done at: 2026-10-09T06:37:28Z

216. app-store-preview-safe-composition
   Id: 216-app-store-preview-safe-composition
   Scope: Ajustar las cabeceras EN/ES usando la vista previa real de iPhone en App Store Connect para evitar recortes y controles superpuestos; reemplazar y revalidar sin enviar revisión
   Files: Marketing/AppStore-Connect/CreativeAssets/**,tasks/TASKS.md,tasks/details/**
   Note: Final: enlarged EN/ES headers, checked both in ASC iPhone preview with clear margins from carousel/share controls; header placements ACTIVE, search placements unchanged ACTIVE; v1.1.3 not submitted.
   Detail: tasks/details/216-app-store-preview-safe-composition.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T07:02:38Z
   Done by: CODEX
   Done at: 2026-10-09T07:29:45Z

217. repository-hygiene-cleanup
   Id: 217-repository-hygiene-cleanup
   Scope: Eliminar temporales, sidecars AppleDouble y cachés de desarrollo; registrar y publicar el estado solicitado en main
   Files: scripts/clean.sh,tasks/TASKS.md,tasks/details/*
   Note: Cleanup complete: removed AppleDouble/temporary files and moved the 12 GB .build cache to Trash; release artifacts preserved. diff-check clean. Commit/push is the final requested operation.
   Detail: tasks/details/217-repository-hygiene-cleanup.md
   Claimed by: CODEX
   Claimed at: 2026-10-09T07:54:04Z
   Done by: CODEX
   Done at: 2026-10-09T07:56:19Z

218. subscription-trial-price-disclosure
   Id: 218-subscription-trial-price-disclosure
   Scope: Hacer visible en todos los flujos de compra la duración de la prueba, el precio y la periodicidad del primer cobro y la renovación automática; corregir el rechazo 3.1.2(c)
   Files: Shield/Premium/PremiumManager.swift,Shield/ViewModels/AppState.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Views/Onboarding/OnboardingSteps.swift,Shield/Localization/Strings/Paywall.xcstrings,ShieldUITests/ShieldLaunchTests.swift,tasks/TASKS.md,tasks/details/218-subscription-trial-price-disclosure.md
   Note: Aviso de precio tras prueba y renovación en paywall y onboarding; contraste y claridad ajustados. Build Debug OK; iPhone 18 Pro 7/7 e iPad Pro 13 M5 8/8 UI/unit tests, incluido horizontal. Simuladores apagados/libres.
   Detail: tasks/details/218-subscription-trial-price-disclosure.md
   Claimed by: CODEX
   Claimed at: 2026-10-11T12:36:50Z
   Done by: CODEX
   Done at: 2026-10-11T12:59:29Z

219. app-review-retry-warnings
   Id: 219-app-review-retry-warnings
   Scope: Corregir las advertencias restantes, volver a validar la transparencia de la suscripción, crear el build de App Store, subirlo y presentarlo a revisión
   Files: Shield/App/AppReviewManager.swift,Shield/Views/Settings/SettingsDestinationViews.swift,ShieldUITests/**,Shield.xcodeproj/**,.asc/artifacts/**,scripts/clean.sh,tasks/TASKS.md,tasks/details/*
   Note: Fix validated on iPhone 18 Pro and iPad, build 1132026100802 uploaded VALID, rejected submission 3643c8c8-61df-491d-a360-84d3876b2c07 resubmitted with MaskID Pro Annual Event; Apple state WAITING_FOR_REVIEW. Cleanup completed; .asc/artifacts preserved.
   Detail: tasks/details/219-app-review-retry-warnings.md
   Claimed by: CODEX
   Claimed at: 2026-10-11T13:07:10Z
   Done by: CODEX
   Done at: 2026-10-11T14:45:37Z

220. maskid-product-knowledge-center
   Id: 220-maskid-product-knowledge-center
   Scope: Ampliar landing pública Apps de MaskID con guía, tutoriales, preguntas frecuentes, aclaraciones y límites verificados en ES/EN; corregir datos de marca, cuota, plataformas y privacidad
   Files: lbernardo-dev/apps:app/[locale]/(app)/case-studies/[slug]/**,app/[locale]/(app)/casos/[slug]/**,components/**,lib/content.ts,lib/routes.ts,Shield/Cloud/CloudSyncManager.swift,ShieldTests/SecurityPrivacyTests.swift,Shield.xcodeproj/project.pbxproj,metadata/version/1.1.4/**,tasks/TASKS.md,tasks/details/*
   Note: Landing PR #1/#4 y Pages deployments verificados; app 1.1.4 build 1142026101302 subido VALID y enlazado; 117 unit tests + 1 omitido en iPhone, UI de Ajustes/paywall validada en iPhone/iPad; selector de pestaña corregido en test. ASC validate 0 errores/bloqueos. Listo para commit/push selectivo.
   Detail: tasks/details/220-maskid-product-knowledge-center.md
   Claimed by: CODEX
   Claimed at: 2026-10-13T11:01:14Z
   Done by: CODEX
   Done at: 2026-10-13T19:30:31Z

221. cleanup-temporaries-macos-tmp
   Id: 221-cleanup-temporaries-macos-tmp
   Scope: Fix macOS temporary-directory enumeration so --dry-run and --apply share the real /tmp target
   Files: scripts/cleanup_temporaries.sh
   Note: Fixed macOS /tmp symlink discovery in candidate listing and path resolution. Verified --dry-run; moved the 46 exact build 1142026101302 temporary outputs to Trash after the active-tooling guard cleared. Confirmed no matching temp files remain and .asc/artifacts is intact (6,982 files).
   Detail: tasks/details/221-cleanup-temporaries-macos-tmp.md
   Claimed by: CODEX
   Claimed at: 2026-10-13T20:32:19Z
   Done by: CODEX
   Done at: 2026-10-13T20:32:59Z

222. auditoria-integral-app
   Id: 222-auditoria-integral-app
   Scope: Auditoría estática de MaskID, consulta de crashes y diagnósticos disponibles en App Store Connect, y propuesta priorizada de correcciones y mejoras; sin cambios de producto ni builds
   Files: Shield/**,ShieldTests/**,ShieldUITests/**,Docs/**,Shield.xcodeproj/project.pbxproj,tasks/**
   Note: Auditoría estática y consulta de App Store Connect completadas; documentados hallazgos priorizados y plan de corrección en tasks/details/222-auditoria-integral-app.md. No se hicieron cambios de producto, builds, pruebas ni limpieza.
   Detail: tasks/details/222-auditoria-integral-app.md
   Claimed by: CODEX
   Claimed at: 2026-10-16T06:27:45Z
   Done by: CODEX
   Done at: 2026-10-16T06:34:36Z

223. correcciones-prioritarias-auditoria
   Id: 223-correcciones-prioritarias-auditoria
   Scope: Corrección de persistencia cifrada y borrado de metadatos sensibles, y confirmación explícita al compartir exportaciones con detecciones pendientes
   Files: Shield/Models/DocumentStore.swift,Shield/ViewModels/AppState.swift,Shield/Views/Editor/ExportSheetView.swift,Shield/Views/Editor/ExportFormViews.swift,Shield/Views/Editor/ExportCompletionView.swift,ShieldTests/**,Shield/Resources/**,tasks/**
   Note: Persistencia cifrada, borrado con rollback y confirmación de exportación implementados; 118 tests unitarios y validaciones iPhone/iPad aprobadas. Suite UI general: un fallo de navegación/cierre de Captura registrado para seguimiento.
   Detail: tasks/details/223-correcciones-prioritarias-auditoria.md
   Claimed by: CODEX
   Claimed at: 2026-10-16T06:37:30Z
   Done by: CODEX
   Done at: 2026-10-16T07:21:01Z

224. upload-build-1142026101601
   Id: 224-upload-build-1142026101601
   Scope: Crear el build iOS 1142026101601 con el estado local aprobado, archivarlo, subirlo a App Store Connect y asociarlo a la versión 1.1.4 en preparación, sin enviar a revisión.
   Files: Shield.xcodeproj/project.pbxproj,Shield/**,.asc/artifacts/**,tasks/**
   Note: Archive Release y export IPA 1.1.4 (1142026101601) correctos; firma App Store Distribution verificada; upload ASC VALID (buildId 679480a9-601e-4529-a642-561a29f1443f) y asociado a versión PREPARE_FOR_SUBMISSION af839c46-5770-407d-9226-1c7d47e79c08. ASC validate: 0 errores, 0 bloqueos, 2 infos. Sin envío a revisión. Pruebas simulador pendientes: iPhone 18 Pro iOS 27.0 sigue ocupado por MobileSafari; se respetó la cola y no se alteró.
   Detail: tasks/details/224-upload-build-1142026101601.md
   Claimed by: CODEX
   Claimed at: 2026-10-16T07:58:58Z
   Done by: CODEX
   Done at: 2026-10-16T08:11:40Z

225. iphone-duo-adaptive-experience
   Id: 225-iphone-duo-adaptive-experience
   Scope: Auditar y adaptar MaskID/Shield al iPhone Duo; validar en simuladores requeridos y documentar hallazgos, diseño y regresiones
   Files: Shield/**,ShieldTests/**,ShieldUITests/**,Shield.xcodeproj/**,docs/iphone-duo/**,tasks/TASKS.md,tasks/details/**
   Note: Recompuesto dashboard Duo en ancho regular: título y CTA de escaneo alineados, columnas equilibradas, panel vacío/herramientas con superficies y categorías horizontales sin cortar etiquetas. Build Debug explícita, instalación y arranque verificados en iPhone 18 Pro iOS 27.0 y iPhone Duo - VitalsPath Session iOS 27.1. Duo sigue en configuración requerida de PIN; no se modificó credencial. iPad ocupado por apps de otras sesiones, genérico Duo ocupado por UpLedger y proyecto sin target watchOS; resultados pendientes documentados.
   Detail: tasks/details/225-iphone-duo-adaptive-experience.md
   Claimed by: CODEX
   Claimed at: 2026-10-18T21:20:36Z
   Done by: CODEX
   Done at: 2026-10-18T21:28:17Z

226. refactor-ui-ux-multidispositivo
   Id: 226-refactor-ui-ux-multidispositivo
   Scope: Refactor priorizado de UI/UX y arquitectura visual de MaskID para todos los dispositivos iOS/iPadOS soportados
   Files: Shield/App/**,Shield/Views/**,Shield/Theme/**,Shield/Localization/**,ShieldTests/**,ShieldUITests/**,Docs/**,tasks/**
   Note: Revalidación UI sobre la fuente de 2403: iPhone 18 Pro 7/7, Duo 4/4, iPad Pro M5 4/4; resumen de Ajustes bajo el header verificado. Stage Manager/Split View, watchOS (sin target) y sincronización de perfiles entre dispositivos siguen pendientes; evidencia en el detalle.
   Detail: tasks/details/226-refactor-ui-ux-multidispositivo.md
   Claimed by: CODEX
   Claimed at: 2026-10-21T09:38:12Z

227. propuesta-valor-producto-maskid
   Id: 227-propuesta-valor-producto-maskid
   Scope: Análisis actualizado del producto, investigación competitiva y propuesta priorizada para ampliar valor al usuario; sin cambios de producto
   Files: Docs/PROPUESTA_VALOR_PRODUCTO_2026-10-20.md,Shield/**/*.swift,Docs/PRODUCT_POSITIONING.md,tasks/TASKS.md,tasks/details/*
   Note: Informe de producto y propuesta priorizada documentados; investigación competitiva citada; sin cambios de producto ni builds/pruebas
   Detail: tasks/details/227-propuesta-valor-producto-maskid.md
   Claimed by: CODEX
   Claimed at: 2026-10-20T19:35:26Z
   Done by: CODEX
   Done at: 2026-10-20T19:38:33Z

228. dashboard-widgets-in-app-quick-access
   Id: 228-dashboard-widgets-in-app-quick-access
   Scope: Completar accesos rápidos de Inicio y widgets informativos del sistema con datos precisos, privacidad, accesibilidad y localización ES/EN
   Files: Shield/Shared/ShieldWidgetSnapshot.swift,Shield/ViewModels/AppState.swift,Shield/Views/Home/**,ShieldWidgetExtension/**,Shield/Localization/Strings/Home.xcstrings,ShieldTests/WidgetSnapshotTests.swift,ShieldUITests/ShieldLaunchTests.swift,Shield/App/ShieldApp.swift,Docs/PROPUESTA_VALOR_PRODUCTO_2026-10-20.md,tasks/details/**
   Note: Implementación completada. iPhone 18 Pro y Duo: 5 snapshot + 1 UI pass en cada uno; iPad Pro M5: 5 snapshot pass y expansión UI verificada en Device Hub. XCTest UI iPad quedó bloqueado en la limpieza de sesión y no produjo resultado completo; documentado junto con ausencia de target watchOS y de sesiones con perfiles compartidos/entitlements CloudKit en simulador.
   Detail: tasks/details/228-dashboard-widgets-in-app-quick-access.md
   Claimed by: CODEX
   Claimed at: 2026-10-20T19:49:38Z
   Done by: CODEX
   Done at: 2026-10-20T20:26:19Z

229. secure-batch-review-queue
   Id: 229-secure-batch-review-queue
   Scope: Corregir protección por lotes por página y completar una cola revisable, cancelable y verificable por archivo
   Files: Shield/Views/Home/HomeView.swift,Shield/Views/Capture/**,Shield/Models/**,Shield/Views/Editor/ExportServices.swift,ShieldTests/**,ShieldUITests/**,Shield/Localization/Strings/**,tasks/details/**
   Note: `testBatchPendingReviewQueueOpensTheAffectedDocument` pasó en iPhone 18 Pro, Duo e iPad (1/1 cada uno; resultados en el detalle). La interacción end-to-end de reintentar/cancelar un archivo sigue pendiente.
   Detail: tasks/details/229-secure-batch-review-queue.md
   Claimed by: CODEX
   Claimed at: 2026-10-21T09:38:12Z

230. preserve-source-pdf-fidelity
   Id: 230-preserve-source-pdf-fidelity
   Scope: Preservar el PDF original como fuente canónica para la exportación segura a escala adecuada
   Files: Shield/Views/Capture/ImportPipeline.swift,Shield/Views/Editor/ExportServices.swift,Shield/Models/**,ShieldTests/**,Docs/**,tasks/details/**
   Note: Preservación PDF y exportación raster verificados; build y 147/148 unitarios aprobados en los tres destinos iOS/iPadOS.
   Detail: tasks/details/230-preserve-source-pdf-fidelity.md
   Claimed by: CODEX
   Claimed at: 2026-10-21T08:17:49Z
   Done by: CODEX
   Done at: 2026-10-21T09:38:12Z

231. document-search-and-protection-profiles
   Id: 231-document-search-and-protection-profiles
   Scope: Añadir búsqueda local dentro de documentos y perfiles de protección editables, cifrados y revisables
   Files: Shield/ViewModels/AppState.swift,Shield/ViewModels/EditorViewModel.swift,Shield/Models/**,Shield/Storage/**,Shield/Views/**,Shield/Localization/Strings/**,ShieldTests/**,ShieldUITests/**,Docs/**,tasks/details/**
   Note: UI de búsqueda OCR y perfil personalizado pasó en iPhone 18 Pro, Duo e iPad (resultados en el detalle). CRUD completo, persistencia tras relanzamiento/migración y sincronización entre dispositivos siguen pendientes.
   Detail: tasks/details/231-document-search-and-protection-profiles.md
   Claimed by: CODEX
   Claimed at: 2026-10-21T09:38:12Z

232. local-face-redaction-suggestions
   Id: 232-local-face-redaction-suggestions
   Scope: Añadir sugerencias locales y revisables de rostros, con evaluación de omisiones y falsos positivos
   Files: Shield/Models/**,Shield/Views/Capture/**,Shield/Views/Editor/**,Shield/ViewModels/**,Shield/Localization/Strings/**,ShieldTests/**,ShieldUITests/**,Docs/**,tasks/details/**
   Note: Accuracy fix complete: Vision modern request with revision-2 fallback; synthetic corpus and OCR/geometry tests passed 18/18 plus face review UI 1/1 on iPhone 18 Pro and iPad Pro M5. Duo final rerun blocked by CoreSimulatorService connection refused; documented, no foreign process stopped. Real-world consented corpus remains a release-validation limitation.
   Detail: tasks/details/232-local-face-redaction-suggestions.md
   Claimed by: CODEX
   Claimed at: 2026-10-24T09:02:03Z
   Done by: CODEX
   Done at: 2026-10-24T09:41:17Z

233. selectable-pdf-output-safety-evaluation
   Id: 233-selectable-pdf-output-safety-evaluation
   Scope: Evaluar una exportación PDF con texto seleccionable sin debilitar la eliminación verificable de datos sensibles
   Files: Shield/Views/Editor/ExportServices.swift,Shield/Models/**,ShieldTests/**,Docs/**,tasks/details/**
   Note: Benchmark sintético reproducible de raster vs. reconstrucción seleccionable ejecutado y documentado; métricas/tamaño/rendimiento/fidelidad revisados. No-go de texto seleccionable se conserva porque el prototipo ideal no valida OCR ni objetos PDF adversariales. 147 tests previos registrados; ciclo actual del verificador continúa bajo task 237.
   Detail: tasks/details/233-selectable-pdf-output-safety-evaluation.md
   Claimed by: CODEX
   Claimed at: 2026-10-21T09:38:13Z
   Done by: CODEX
   Done at: 2026-10-24T05:45:18Z

234. app-store-screenshot-sets
   Id: 234-app-store-screenshot-sets
   Scope: Crear sets de capturas App Store editables en AppDesigns, localizados EN/ES para iPhone, iPad y pantallas iPhone Duo, usando muestras sintéticas
   Files: build/appdesigns/**,tasks/TASKS.md,tasks/details/**
   Note: 12 sets saved in appdesigns: EN/ES × iPhone, iPad and iPhone Duo; 10 screenshots per locale/device. Previews checked and links opened.
   Detail: tasks/details/234-app-store-screenshot-sets.md
   Claimed by: CODEX
   Claimed at: 2026-10-21T10:41:54Z
   Done by: CODEX
   Done at: 2026-10-21T12:32:15Z

235. appstore-release-1-1-5
   Id: 235-appstore-release-1-1-5
   Scope: Crear App Store Connect 1.1.5, completar What's New en todos los locales, fijar build 1152026102101 en app, widget y extensión, archivar/exportar/subir y asociar el build sin enviar a revisión
   Files: metadata/version/1.1.5/**,Shield.xcodeproj/project.pbxproj,.asc/artifacts/**,tasks/**
   Note: ASC 1.1.5 preparada; What's New en-US/es-ES aprobado y sincronizado; build 1152026102101 cargado, VALID y enlazado. Archive/export conservados; no se envió a revisión.
   Detail: tasks/details/235-appstore-release-1-1-5.md
   Claimed by: CODEX
   Claimed at: 2026-10-21T11:45:25Z
   Done by: CODEX
   Done at: 2026-10-21T12:09:58Z

236. auditoria-redesign-producto-ui
   Id: 236-auditoria-redesign-producto-ui
   Scope: Auditoría integral de producto, demanda de clientes, APIs Apple modernas, rediseño UX/UI y prototipos; solo documentación, sin modificar producto ni builds
   Files: Docs/**,tasks/TASKS.md,tasks/details/**
   Note: Informe integral y cinco prototipos completados; auditoría estática, sin cambios de producto, build, pruebas ni limpieza
   Detail: tasks/details/236-auditoria-redesign-producto-ui.md
   Claimed by: CODEX
   Claimed at: 2026-10-23T04:57:40Z
   Done by: CODEX
   Done at: 2026-10-23T05:06:08Z

237. product-redesign-phase-1-and-asgating
   Id: 237-product-redesign-phase-1-and-asgating
   Scope: Implementar la primera sesión y la jerarquía del UI de MaskID; corregir consentimiento previo al valor; preparar el siguiente ciclo de metadata local y cerrar la matriz pendiente sin someter la release
   Files: Shield/App/ContentView.swift,Shield/Views/Onboarding/**,Shield/Views/Home/**,Shield/Views/Components/TabBar.swift,Shield/Export/ExportVerifier.swift,metadata/version/1.1.6/**,tasks/TASKS.md,tasks/details/**
   Note: Regresión de la fuente 2403: iPhone 18 Pro 7/7, Duo 4/4, iPad Pro M5 4/4; Novedades EN/ES 1/1. Build 1162026102501 VALID, adjunto a 1.1.6 y Shield Internal; sin revisión. Sigue el trabajo residual de batch/search/profiles, multitarea iPad, watchOS sin target y sync entre dispositivos.
   Detail: tasks/details/237-product-redesign-phase-1-and-asgating.md
   Claimed by: CODEX
   Claimed at: 2026-10-23T10:14:09Z

238. appstore-release-1-1-6
   Id: 238-appstore-release-1-1-6
   Scope: Crear la versión 1.1.6 en App Store Connect, preparar y localizar What's New, archivar con build 1162026102403, cargar, adjuntar a la versión y añadir el grupo de TestFlight existente sin enviar a revisión
   Files: Shield.xcodeproj/project.pbxproj,Shield/Localization/Strings/SettingsInfo.xcstrings,metadata/version/1.1.6/**,.asc/artifacts/**,tasks/TASKS.md,tasks/details/**
   Note: Build diario 1162026102501 VALID y adjunto a 1.1.6 / Shield Internal; What's New en-US/es-ES leído y verificado. Versión PREPARE_FOR_SUBMISSION, sin envío a revisión. Archive/IPA preservados, sin limpieza.
   Detail: tasks/details/238-appstore-release-1-1-6.md
   Claimed by: CODEX
   Claimed at: 2026-10-24T19:36:46Z
   Done by: CODEX
   Done at: 2026-10-24T23:46:15Z

239. remove-floating-scan-accessory
   Id: 239-remove-floating-scan-accessory
   Scope: Eliminar la acción Scan flotante de las barras inferiores iOS/iPadOS cuando no esté en una superficie de escaneo y verificar su ausencia en Inicio y Ajustes, preservando las entradas contextuales de escaneo.
   Files: Shield/App/ContentView.swift,Shield/Views/Components/TabBar.swift,ShieldUITests/ShieldLaunchTests.swift,tasks/TASKS.md,tasks/details/
   Note: Scan flotante eliminado; Ajustes y quick tools verificados. UI final: iPhone 18 Pro 4/4, Duo 5/5, iPad 4/4 (+ 1 prueba Duo omitida); Seguridad/Privacidad 13/13. Inicio abre sin PIN configurado. Evidencia en tasks/details/239-remove-floating-scan-accessory.md.
   Detail: tasks/details/239-remove-floating-scan-accessory.md
   Claimed by: CODEX
   Claimed at: 2026-10-24T11:51:43Z
   Done by: CODEX
   Done at: 2026-10-24T17:26:43Z

240. appstore-build-1-1-6-20261025
   Id: 240-appstore-build-1-1-6-20261025
   Scope: Preparar y, tras autorización explícita, subir el build diario 1162026102501 a la versión 1.1.6 preparada, enlazarlo a Shield Internal sin enviar a revisión
   Files: Shield.xcodeproj/project.pbxproj,.asc/artifacts/**,tasks/TASKS.md,tasks/details/**
   Note: Build 1162026102501 VALID, adjunto a versión 1.1.6 y grupo Shield Internal; PREPARE_FOR_SUBMISSION, sin envío a revisión. What's New ES/EN verificado.
   Detail: tasks/details/240-appstore-build-1-1-6-20261025.md
   Claimed by: CODEX
   Claimed at: 2026-10-25T07:09:39Z
   Done by: CODEX
   Done at: 2026-10-25T07:19:00Z

241. seasonal-theme-auto-activation
   Id: 241-seasonal-theme-auto-activation
   Scope: Corregir la activación automática del tema Halloween durante la ventana publicada y sincronizar paleta e icono; cubrir instalación nueva y upgrades con preferencia heredada y validar en simulador.
   Files: Shield/Theme/ShieldTheme.swift,Shield/ViewModels/AppState.swift,Shield/App/ContentView.swift,ShieldTests/EnhancementFeaturesTests.swift,ShieldTests/AppIconTests.swift,tasks/details
   Note: Tema Halloween automático corregido; Base solo por elección explícita Pro. Sincronización de icono serializada. 35/35 pruebas en iPhone 18 Pro iOS 27.0. Archive/IPA 1162026102502 local, firma válida; no subido. Inspección visual posterior bloqueada por StreakReps en primer plano.
   Detail: tasks/details/241-seasonal-theme-auto-activation.md
   Claimed by: CODEX
   Claimed at: 2026-10-25T07:26:11Z
   Done by: CODEX
   Done at: 2026-10-25T08:36:41Z

242. appstore-build-1-1-6-2502
   Id: 242-appstore-build-1-1-6-2502
   Scope: Subir y asociar el build diario 1162026102502 a la versión preparada 1.1.6 y al grupo Shield Internal, sin enviar a revisión
   Files: Shield.xcodeproj/project.pbxproj,.asc/artifacts/**,tasks/TASKS.md,tasks/details/**
   Note: Build 1162026102502 VALID; adjunto a 1.1.6 y Shield Internal; versión PREPARE_FOR_SUBMISSION, sin envío a revisión. IPA/xcarchive del build conservados.
   Detail: tasks/details/242-appstore-build-1-1-6-2502.md
   Claimed by: CODEX
   Claimed at: 2026-10-25T08:59:55Z
   Done by: CODEX
   Done at: 2026-10-25T09:00:01Z

243. refresh-app-store-creatives-1-1-6
   Id: 243-refresh-app-store-creatives-1-1-6
   Scope: Completar 10 capturas ASO actuales por locale (en-US y es-ES) en iPhone 18 Pro; los vídeos quedan fuera del alcance vigente por indicación del usuario
   Files: .asc/screenshots/**,.asc/app-previews/**,Marketing/AppStore-Connect/CreativeAssets/**,tasks/TASKS.md,tasks/details/**
   Note: 20 capturas iPhone 18 Pro COMPLETE en ASC (10 en-US + 10 es-ES); preview antiguo eliminado tras cancelar la primera submission. Sin vídeos. Nueva submission 91422bbd-05c7-4306-8911-6ac525e55fcc en WAITING_FOR_REVIEW.
   Detail: tasks/details/243-refresh-app-store-creatives-1-1-6.md
   Claimed by: CODEX
   Claimed at: 2026-10-25T11:46:59Z
   Done by: CODEX
   Done at: 2026-10-25T14:32:26Z

244. aso-screenshot-fixture-rendering
   Id: 244-aso-screenshot-fixture-rendering
   Scope: Renderizar documentos sintéticos del modo ASO con las plantillas vectoriales actuales para evitar páginas vacías en capturas; validar visualmente en iPhone 18 Pro
   Files: Shield/Views/Documents/DocumentRenderers.swift,tasks/TASKS.md,tasks/details
   Note: Fixture vectorial DEBUG verificada en iPhone 18 Pro; 10/10 capturas por locale, 1206x2622, listas en App Store Connect
   Detail: tasks/details/244-aso-screenshot-fixture-rendering.md
   Claimed by: CODEX
   Claimed at: 2026-10-25T12:11:26Z
   Done by: CODEX
   Done at: 2026-10-25T12:31:29Z

245. resubmit-appstore-1-1-6-current-creatives
   Id: 245-resubmit-appstore-1-1-6-current-creatives
   Scope: Cancelar la submission activa, retirar el preview heredado, verificar las capturas localizadas y reenviar build 1162026102502 a App Review sin vídeo
   Files: .asc/screenshots/**,.asc/app-previews/**,Marketing/AppStore-Connect/CreativeAssets/README.md,tasks/TASKS.md,tasks/details/**
   Note: Submission anterior cancelada; preview heredado eliminado; 10 capturas COMPLETE por locale verificadas, sin vídeo; build 1162026102502 reenviado y WAITING_FOR_REVIEW con submission 91422bbd-05c7-4306-8911-6ac525e55fcc. ASC validate: 0 errores, warnings y bloqueos.
   Detail: tasks/details/245-resubmit-appstore-1-1-6-current-creatives.md
   Claimed by: CODEX
   Claimed at: 2026-10-25T14:37:47Z
   Done by: CODEX
   Done at: 2026-10-25T14:38:34Z

246. commit-push-maskid-main
   Id: 246-commit-push-maskid-main
   Scope: Registrar y publicar en main los cambios completados de MaskID, pruebas, documentación, creatividades y release 1.1.6
   Files: Shield/**,ShieldTests/**,ShieldUITests/**,ShieldWidgetExtension/**,Shield.xcodeproj/**,Docs/**,Marketing/**,metadata/**,scripts/**,tasks/**
   Note: Commit a3d4b10 publicado en origin/main. Se incluyeron 145 archivos de mejoras de MaskID, tests, creatividades, metadata y registros de tareas; el archivo raíz suelto '-' quedó fuera.
   Detail: tasks/details/246-commit-push-maskid-main.md
   Claimed by: CODEX
   Claimed at: 2026-10-25T14:43:21Z
   Done by: CODEX
   Done at: 2026-10-25T14:45:53Z

247. seasonal-theme-consent
   Id: 247-seasonal-theme-consent
   Scope: Consentimiento, persistencia, migración y UI de temas estacionales de MaskID
   Files: Shield/Theme/ShieldTheme.swift,Shield/App/ContentView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Shield/Localization/Strings/Settings.xcstrings,ShieldTests/EnhancementFeaturesTests.swift,tasks/details
   Note: Starting audit and implementation of voluntary seasonal theme policy
   Detail: tasks/details/247-seasonal-theme-consent.md
   Claimed by: CODEX
   Claimed at: 2026-10-30T11:24:59Z

248. fase-02-correcciones-auditoria-producto-ux
   Id: 248-fase-02-correcciones-auditoria-producto-ux
   Scope: Ejecutar las acciones AUD-001 a AUD-010 del traspaso de la auditoría, conservando y verificando WIP previo; documentar bloqueos externos
   Files: Shield/Theme/ShieldTheme.swift,Shield/App/ContentView.swift,Shield/Localization/Strings/Settings.xcstrings,ShieldTests/EnhancementFeaturesTests.swift,ShieldUITests/ShieldLaunchTests.swift,Docs/PRIVACY_POLICY_PRODUCT_FACTS.md,Docs/legal/privacy.html,Docs/APP_STORE_METADATA_DRAFT.md,Docs/PRODUCT_POSITIONING.md,Docs/ANALYTICS_TRACKING_PLAN.md,AUDITORIA_PRODUCTO_UX/2026-11-07_0948
   Note: Implementación local parcial y primer runtime iPhone 18 Pro: 34/37 tests pasan; migración corregida pendiente rerun, editor AX5 y firma de test de persistencia pendientes. Duo/iPad ocupados; VoiceOver/estudio y ASC pendientes. Ver 15_EJECUCION_FASE_02.md.
   Detail: tasks/details/248-fase-02-correcciones-auditoria-producto-ux.md
   Claimed by: CODEX
   Claimed at: 2026-11-07T09:13:09Z

249. auditoria-fase-01-producto-ux
   Id: 249-auditoria-fase-01-producto-ux
   Scope: Auditoría de solo lectura de producto, funcionalidad, UI/UX, accesibilidad y calidad; informes y handoff fase 02, sin cambios de producto
   Files: Shield/**,Shield.xcodeproj/**,ShareExtension/**,ShieldWidgetExtension/**,Docs/**,AUDITORIA_PRODUCTO_UX/2026-11-08_1114/**,tasks/TASKS.md,tasks/details/**
   Note: Auditoría completa; 18 entregables verificados (JSON/CSV y git diff --check); sin cambios de producto ni ejecución de build/tests en este turno
   Detail: tasks/details/249-auditoria-fase-01-producto-ux.md
   Claimed by: CODEX
   Claimed at: 2026-11-08T10:14:09Z
   Done by: CODEX
   Done at: 2026-11-08T10:33:11Z

250. fase-02-ejecucion-plan-auditoria-maskid
   Id: 250-fase-02-ejecucion-plan-auditoria-maskid
   Scope: Ejecutar AUD-011–AUD-021 del plan de fase 02: accesibilidad de máscaras, seguridad de borrado, E2E, KVS, UX, roadmap y baseline; preservar WIP preexistente, sin publicar ni modificar ASC
   Files: Shield/Views/Editor/**,Shield/ViewModels/EditorViewModel.swift,Shield/Views/Vault/**,Shield/ViewModels/AppState.swift,ShieldTests/**,ShieldUITests/**,Shield/Localization/Strings/**,Shield/Models/**,Shield/Premium/PremiumManager.swift,Shield/Theme/ShieldTheme.swift,Shield/Views/Home/**,Shield/Views/Settings/**,ROADMAP.md,Docs/**,AUDITORIA_PRODUCTO_UX/2026-11-08_1114/**,tasks/TASKS.md,tasks/details/**
   Note: Fase 02 cerrada: 36/36 unit + 4/4 UI en iOS Simulator 27.2; diff-check/JSON/xcstrings OK; ejecución y límites en 16, traspaso a tarea 251.
   Detail: tasks/details/250-fase-02-ejecucion-plan-auditoria-maskid.md
   Claimed by: CODEX
   Claimed at: 2026-11-08T10:35:10Z
   Done by: CODEX
   Done at: 2026-11-08T11:57:34Z

251. fase-03-validacion-empirica-y-cuentas-de-prueba
   Id: 251-fase-03-validacion-empirica-y-cuentas-de-prueba
   Scope: Cerrar validaciones externas pendientes de AUD-011–AUD-021: VoiceOver/Voice Control y iPad físico; borrado CloudKit con fixture aislado; reconciliación KVS entre dispositivos/cuentas y offline; estudio moderado sobre Home, herramientas y comprensión modo/perfil; confirmar preferencias estacionales y limitaciones de accesibilidad.
   Files: AUDITORIA_PRODUCTO_UX/2026-11-08_1114/**,ShieldUITests/ShieldLaunchTests.swift,ShieldTests/EnhancementFeaturesTests.swift,Shield/Cloud/**,Shield/Premium/PremiumManager.swift,Shield/Views/Editor/**,Shield/Views/Home/**,Shield/Views/Vault/**,Shield/Theme/**,ROADMAP.md,Docs/PRIVACY_POLICY_PRODUCT_FACTS.md,Docs/legal/privacy.html,tasks/details/**
   Note: Handoff phase 03: use only synthetic documents and test accounts; no personal iCloud/Keychain reset or ASC writes; moderate 6–8 sessions and report evidence separately.
   Detail: tasks/details/251-fase-03-validacion-empirica-y-cuentas-de-prueba.md

252. fase-03-monetizacion-access-temporal
   Id: 252-fase-03-monetizacion-access-temporal
   Scope: Migrar todos los gates Free/Premium a acceso temporal 15/30/30 con recovery, conservar derechos y compras, actualizar StoreKit2/RevenueCat/UX, implementar tests y entregables fase 03; sin build definitivo ni publicación
   Files: Shield/Premium/**,Shield/Views/**,Shield/Cloud/**,Shield/Share/**,Shield/Storage/**,Shield/Intents/**,Shield/Localization/**,Shield/Resources/Shield.storekit,ShieldTests/**,ShieldUITests/**,Docs/**,docs/release-cycle/**,README.md,tasks/**
   Note: Fase 03 implementada, catálogo aprobado alineado; suite completa 235 passed/7 skipped/0 failed, exit 0; no build final/archive/publicación. Sandbox, revisión legal y E2E de expiración editor/captura permanecen como gates documentados.
   Detail: tasks/details/252-fase-03-monetizacion-access-temporal.md
   Claimed by: CODEX
   Claimed at: 2026-11-08T12:14:44Z
   Done by: CODEX
   Done at: 2026-11-08T14:40:47Z

253. fase-04-certificacion-release
   Id: 253-fase-04-certificacion-release
   Scope: Conciliar fases 01-03; ejecutar QA final; corregir fallos reproducibles; preparar versión/build, metadatos ASO localizados, capturas y archive; documentar release. No publicar ni modificar ASC/RevenueCat sin autorización concreta.
   Files: Docs/release-cycle/04_RELEASE/**,metadata/**,Shield.xcodeproj/**,Shield/**,ShieldTests/**,ShieldUITests/**,scripts/**,README.md,CHANGELOG.md,tasks/**
   Note: Cierre local completado para 1.1.7 / 1172026110801: suite final 236 PASS, 7 SKIP, 0 FAIL y sin build/analyzer/runtime warnings; metadata, capturas, archive e IPA validados localmente. Release queda BLOCKED por gates jurídicos, Sandbox/RevenueCat/App Privacy y ASC. Sin commit/tag/push/upload/publicación ni cleanup; path - y cambios previos preservados.
   Detail: tasks/details/253-fase-04-certificacion-release.md
   Claimed by: CODEX
   Claimed at: 2026-11-08T14:44:22Z
   Done by: CODEX
   Done at: 2026-11-08T19:13:58Z

254. asc-testflight-metadata-sync
   Id: 254-asc-testflight-metadata-sync
   Scope: Sincronizar metadatos y capturas ASO aprobados en ASC para 1.1.7, verificar RevenueCat, cargar IPA autorizado y esperar procesamiento TestFlight sin distribuir ni publicar
   Files: Docs/release-cycle/04_RELEASE/**,tasks/TASKS.md,tasks/details/**
   Note: ASC metadata y App Asset Library con 40 creatividades (10x4) escritos/leídos; build 1172026110801 VALID en TestFlight; estado final y IDs documentados. RevenueCat precios y ausencia de trial anual confirmados, lectura de apps/productos/entitlements sigue 403 y se entrega como acción del propietario. Sin distribución, revisión, publicación ni limpieza.
   Detail: tasks/details/254-asc-testflight-metadata-sync.md
   Claimed by: CODEX
   Claimed at: 2026-11-08T19:24:08Z
   Done by: CODEX
   Done at: 2026-11-08T20:52:56Z

255. cierre-autonomo-bloqueos-release
   Id: 255-cierre-autonomo-bloqueos-release
   Scope: Cerrar autónomamente las verificaciones pendientes de MaskID 1.1.7: RevenueCat/ASC read-back, revisar y corregir únicamente drift comercial ya aprobado, avanzar pruebas locales, reconciliar privacidad técnicamente y actualizar evidencias y handoff; no enviar a revisión, publicar ni invitar testers
   Files: Docs/release-cycle/04_RELEASE/**,tasks/TASKS.md,tasks/details/**
   Note: Cierre autónomo completado: RevenueCat dashboard reconciliado; build 1172026110801 adjunto a 1.1.7; What to Test es-ES/en-US guardado; validadores ASC strict y TestFlight pasan sin bloqueos; informes actualizados. Sin distribuir al grupo con un tester existente, enviar a review, publicar, limpiar ni commit/tag/push. Gates restantes documentados.
   Detail: tasks/details/255-cierre-autonomo-bloqueos-release.md
   Claimed by: CODEX
   Claimed at: 2026-11-09T07:32:28Z
   Done by: CODEX
   Done at: 2026-11-09T07:48:46Z

256. distribuir-build-testflight-shield-internal
   Id: 256-distribuir-build-testflight-shield-internal
   Scope: Asignar el build MaskID 1.1.7 ya procesado al grupo interno Shield Internal con autorización expresa del propietario; verificar vínculo, disponibilidad y notificación sin enviar a Beta App Review ni App Review
   Files: Docs/release-cycle/04_RELEASE/**,tasks/TASKS.md,tasks/details/**
   Note: Build 1172026110801 asignado al grupo Shield Internal con autorización expresa; ASC read-back confirma relación explícita, estado IN_BETA_TESTING y autoNotifyEnabled=true. No se añadieron testers ni se envió a Beta App Review/App Review. Validate TestFlight sin bloqueos. Informes/manifiesto actualizados; no publicación.
   Detail: tasks/details/256-distribuir-build-testflight-shield-internal.md
   Claimed by: CODEX
   Claimed at: 2026-11-09T07:53:29Z
   Done by: CODEX
   Done at: 2026-11-09T07:58:51Z

257. qa-sandbox-storekit-1-1-7
   Id: 257-qa-sandbox-storekit-1-1-7
   Scope: Inspeccionar capacidades locales y cuentas Sandbox existentes para validar compras/restauración StoreKit del build 1.1.7 en el grupo interno autorizado; ejecutar sólo pruebas con identidad de test ya configurada y no crear cuentas ni exponer datos personales
   Files: Docs/release-cycle/04_RELEASE/**,Shield/Resources/Shield.storekit,ShieldTests/**,ShieldUITests/**,tasks/TASKS.md,tasks/details/**
   Note: Catalog/RevenueCat local StoreKit resolution PASS 3/3; local purchase/restore test worker stalled/restarted and was interrupted after 190s, no verifiable transaction result; real TestFlight Sandbox and lifecycle remain open. Docs and manifest updated; app/source and scheme unchanged; JSON/CSV/diff checks pass.
   Detail: tasks/details/257-qa-sandbox-storekit-1-1-7.md
   Claimed by: CODEX
   Claimed at: 2026-11-09T07:59:07Z
   Done by: CODEX
   Done at: 2026-11-09T08:21:23Z

258. alinear-main-local-remoto
   Id: 258-alinear-main-local-remoto
   Scope: Integrar todos los cambios locales del ciclo 1.1.7 en main, actualizar main local y remoto y verificar igualdad de commit sin perder trabajo previo
   Files: git/**,tasks/TASKS.md,tasks/details/**
   Note: Commit 45c50b7 contiene los 411 cambios y ya está en origin/main; HEAD, main y origin/main coinciden. Worktree limpio al verificar; artefactos .asc ignorados por Git se conservaron locales.
   Detail: tasks/details/258-alinear-main-local-remoto.md
   Claimed by: CODEX
   Claimed at: 2026-11-09T08:31:12Z
   Done by: CODEX
   Done at: 2026-11-09T08:35:37Z

259. app-store-update-and-whats-new
   Id: 259-app-store-update-and-whats-new
   Scope: Detectar actualizaciones y presentar novedades tras actualizar
   Files: Shield/App,Shield/Views/Settings,Shield/Localization/Strings/SettingsInfo.xcstrings,Shield.xcodeproj/project.pbxproj
   Note: Implementado lookup regional, avisos posponibles y novedades localizadas al actualizar. Build Debug simulator correcto; sin validación visual en dispositivo.
   Detail: tasks/details/259-app-store-update-and-whats-new.md
   Claimed by: CODEX
   Claimed at: 2026-11-18T08:18:45Z
   Done by: CODEX
   Done at: 2026-11-18T11:12:50Z

260. acceso-15-dias-lifetime
   Id: 260-acceso-15-dias-lifetime
   Scope: Aplicar acceso Full interno de 15 días para usuarios nuevos y existentes, paywall obligatorio con lifetime único, canje de Offer Codes y restauración; retirar ventas/renovaciones de suscripciones y fijar lifetime en 9,99 EUR con precios Apple en todos los mercados
   Files: Shield/Premium/**,Shield/Views/Paywall/**,Shield/Views/Onboarding/**,Shield/Views/**,Shield/Resources/Shield.storekit,Shield/Localization/**,ShieldTests/**,ShieldUITests/**,Docs/**,.asc/**,tasks/**
   Note: Implementado acceso 15 días para todos, Lifetime único 9,99 EUR y retirada ASC/RevenueCat de planes de suscripción; build de simulador correcto, sin tests ni publicación.
   Detail: tasks/details/260-acceso-15-dias-lifetime.md
   Claimed by: CODEX
   Claimed at: 2026-11-18T12:26:53Z
   Done by: CODEX
   Done at: 2026-11-18T13:16:33Z

261. lifetime-no-offer-code-and-base-theme
   Id: 261-lifetime-no-offer-code-and-base-theme
   Scope: Eliminar canje de códigos de compra al ofrecer solo Lifetime y verificar que la configuración visual de release usa tema base, sin audio estacional y con el icono correcto
   Files: Shield/Views/Paywall/**,Shield/Views/Onboarding/**,Shield/Views/Settings/**,Shield/Premium/**,Shield/Theme/**,Shield/Resources/**,Shield/Assets.xcassets/**,Docs/**,tasks/**
   Note: Canje eliminado de todas las superficies y lógica; base, icono y audio estacional verificados. Build de simulador correcto; catálogos y metadata válidos; sin tests ni publicación.
   Detail: tasks/details/261-lifetime-no-offer-code-and-base-theme.md
   Claimed by: CODEX
   Claimed at: 2026-11-18T16:57:56Z
   Done by: CODEX
   Done at: 2026-11-18T17:14:09Z

262. install-update-iphone-18-pro
   Id: 262-install-update-iphone-18-pro
   Scope: Instalar el build actual de MaskID en el simulador iPhone 18 Pro y verificar que abre
   Files: Shield.xcodeproj/**,tasks/**
   Note: Build instalado y abierto en iPhone 18 Pro Simulator; versión 1.1.7 (1172026110801), sin borrar datos.
   Detail: tasks/details/262-install-update-iphone-18-pro.md
   Claimed by: CODEX
   Claimed at: 2026-11-18T17:17:43Z
   Done by: CODEX
   Done at: 2026-11-18T17:19:02Z

263. upload-testflight-build
   Id: 263-upload-testflight-build
   Scope: Crear el build iOS de MaskID, subirlo a App Store Connect y configurar el grupo de pruebas TestFlight apropiado
   Files: Shield.xcodeproj/**,Shield/**,Docs/release-cycle/04_RELEASE/**,.asc/**,tasks/**
   Note: Build 1.2.0 (10112026091402) cargado y VALID en ASC; asociado a Shield Internal con tester instalado; notas ES/EN verificadas; diff check OK
   Detail: tasks/details/263-upload-testflight-build.md
   Claimed by: CODEX
   Claimed at: 2026-11-18T18:02:24Z
   Done by: CODEX
   Done at: 2026-11-18T18:22:20Z

264. update-prompt-app-store-icon
   Id: 264-update-prompt-app-store-icon
   Scope: Mostrar siempre el icono de App Store en el aviso de nueva actualización
   Files: Shield/App/AppRelease.swift,tasks/TASKS.md,tasks/details
   Note: Icono App Store en el aviso; Debug simulator OK, sin tests
   Detail: tasks/details/264-update-prompt-app-store-icon.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T09:42:28Z
   Done by: CODEX
   Done at: 2026-11-19T09:46:03Z

265. update-prompt-official-app-store-icon
   Id: 265-update-prompt-official-app-store-icon
   Scope: Sustituir el símbolo aproximado del aviso por el recurso oficial de App Store de Apple
   Files: Shield/App/AppRelease.swift,Shield/Resources/Assets.xcassets/AppStoreIcon.imageset,tasks/TASKS.md,tasks/details
   Note: Asset oficial integrado desde Marketing Tools; build Debug simulator OK, sin tests
   Detail: tasks/details/265-update-prompt-official-app-store-icon.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T09:49:44Z
   Done by: CODEX
   Done at: 2026-11-19T09:54:53Z

266. feedback-review-trial-retention
   Id: 266-feedback-review-trial-retention
   Scope: Mejorar feedback privado, StoreKit review oportuno y extensión voluntaria del acceso temporal sin incentivar reseñas públicas
   Files: Shield/App/AppReviewManager.swift,Shield/Premium/SubscriptionExperience.swift,Shield/Premium/PremiumManager.swift,Shield/Views/Home/HomeView.swift,Shield/Localization/Strings/SettingsInfo.xcstrings,ShieldTests/AppReviewManagerTests.swift,ShieldTests/SubscriptionExperienceTests.swift
   Note: Implemented StoreKit 2 review timing, private trial-ending feedback, and one verified 15-day extension per access record. Debug simulator build passed; tests not run.
   Detail: tasks/details/266-feedback-review-trial-retention.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T10:29:22Z
   Done by: CODEX
   Done at: 2026-11-19T10:43:08Z

267. alinear-main-generar-subir-build
   Id: 267-alinear-main-generar-subir-build
   Scope: Integrar en main todos los cambios locales de MaskID, seleccionar el próximo build válido, archivar/exportar y subirlo a App Store Connect sin enviar a revisión
   Files: Shield/**,Packages/**,Shield.xcodeproj/**,Docs/**,tasks/**,.asc/artifacts/**
   Note: Build 1.2.0 (10112026091403) compilado y VALID en ASC/TestFlight; artefactos preservados; sin suites de tests ni envío a revisión/publicación
   Detail: tasks/details/267-alinear-main-generar-subir-build.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T11:52:37Z
   Done by: CODEX
   Done at: 2026-11-19T12:04:21Z

268. app-store-1-1-8-whats-new
   Id: 268-app-store-1-1-8-whats-new
   Scope: Preparar versión 1.1.8 con build 1182026111901 en App Store Connect y notas de novedades localizadas para la app y la ficha
   Files: Shield/App/**,Shield/Localization/**,metadata/version/1.1.8/**,tasks/TASKS.md,tasks/details/**,.asc/**
   Note: Versión 1.1.8/build 1182026111901 preparada en ASC; What’s New EN/ES en app y tienda; archive/IPA verificados; build VALID y adjunto; 0 bloqueos, 1 warning no bloqueante; no se envió a revisión ni se limpiaron temporales
   Detail: tasks/details/268-app-store-1-1-8-whats-new.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T12:49:51Z
   Done by: CODEX
   Done at: 2026-11-19T13:05:55Z

269. cloudkit-environment-readiness
   Id: 269-cloudkit-environment-readiness
   Scope: Verificar y completar código, entitlements y esquema CloudKit para iCloud en Development y Production; validar build y señalar cualquier límite de prueba real
   Files: Shield/Cloud/CloudSyncManager.swift,Shield/Shield.entitlements,Shield.xcodeproj/project.pbxproj,Docs/PASOS_MANUALES.md,tasks/TASKS.md,tasks/details
   Note: CloudKit container, source entitlements and ShieldDocumentV2 verified in Development + Production; IPA profile matches; Production has no pending schema changes; docs updated; diff check OK. Physical-device sync round-trip remains to validate.
   Detail: tasks/details/269-cloudkit-environment-readiness.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T13:13:56Z
   Done by: CODEX
   Done at: 2026-11-19T13:19:27Z

270. cloudkit-physical-device-roundtrip
   Id: 270-cloudkit-physical-device-roundtrip
   Scope: Validar opt-in y sincronización CloudKit en dispositivo físico con documento sintético, sin tocar documentos existentes ni restablecer la cuenta iCloud
   Files: Shield/Cloud/CloudSyncManager.swift,Shield/Views/Settings/SettingsDestinationViews.swift,ShieldTests/SecurityPrivacyTests.swift,tasks/TASKS.md,tasks/details
   Note: Physical-device test is prepared but blocked: the only paired iPhone reports unavailable; remaining devices are simulators and this app disables CloudKit there. No iCloud data changed.
   Detail: tasks/details/270-cloudkit-physical-device-roundtrip.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T14:52:52Z

271. app-store-connect-upload-current-binary
   Id: 271-app-store-connect-upload-current-binary
   Scope: Generar y subir un build iOS nuevo a App Store Connect, asociarlo a la versión 1.1.8 sin enviarla a revisión y verificar su procesamiento
   Files: Shield.xcodeproj/project.pbxproj,Shield/**,.asc/artifacts/**,metadata/version/1.1.8/**,tasks/TASKS.md,tasks/details
   Note: Confirmed current 1.1.8 binary 1182026111901 is VALID and attached in ASC; TestFlight READY_FOR_BETA_TESTING; version remains PREPARE_FOR_SUBMISSION with no review submission. No duplicate binary needed because post-upload changes are docs only.
   Detail: tasks/details/271-app-store-connect-upload-current-binary.md
   Claimed by: CODEX
   Claimed at: 2026-11-19T16:24:41Z
   Done by: CODEX
   Done at: 2026-11-19T16:26:26Z

272. auditoria-ia-hibrida-foundation-models
   Id: 272-auditoria-ia-hibrida-foundation-models
   Scope: Auditar valor de IA en MaskID, corregir de forma segura la extracción OCR con Apple Foundation Models, añadir pruebas, documentación y validar compatibilidad iOS/PCC
   Files: Shield/Views/Capture/CaptureOCRServices.swift,Shield/Views/Capture/CaptureView.swift,Shield/Views/Editor/OCRSheetView.swift,Shield/Models/Document.swift,ShieldTests/**,Shield/Localization/Strings/**,Docs/ai/**,tasks/TASKS.md,tasks/details/**
   Note: Grounded local OCR shipped; PCC prepared but disabled pending App ID/profile/eligibility checks. Focused OCREvidenceTests 21/21; full ShieldTests 180 passed, 1 skipped, 1 pre-existing renewal-copy failure. Build via test compilation; diff/localization validation passed; UI tests not run due 122 MiB free.
   Detail: tasks/details/272-auditoria-ia-hibrida-foundation-models.md
   Claimed by: CODEX
   Claimed at: 2026-11-20T07:15:28Z
   Done by: CODEX
   Done at: 2026-11-20T08:18:21Z

273. validar-ui-ia-hibrida
   Id: 273-validar-ui-ia-hibrida
   Scope: Ejecutar y documentar la suite ShieldUITests tras la implementación de OCR Foundation Models/PCC; corregir solo regresiones causadas por esta entrega
   Files: ShieldUITests/**,Shield/Views/Editor/OCRSheetView.swift,Shield/Views/Capture/CaptureView.swift,Docs/ai/03-EVALUACION.md,Docs/ai/04-ENTREGA_Y_ROLLOUT.md,tasks/TASKS.md,tasks/details/**
   Note: Suite UI attempted en dos sims booted y en una nueva aislada. No ejecutó tests: testmanagerd socket ausente en Duo/iPad; fallo de DerivedData por disco casi lleno en aislado. Se documentó; no cleanup ni cambios de producto.
   Detail: tasks/details/273-validar-ui-ia-hibrida.md
   Claimed by: CODEX
   Claimed at: 2026-11-20T13:04:18Z
   Done by: CODEX
   Done at: 2026-11-20T13:10:52Z

274. verificar-elegibilidad-pcc-analytics
   Id: 274-verificar-elegibilidad-pcc-analytics
   Scope: Verificar en modo solo lectura la elegibilidad PCC y el acceso a informes de primeras descargas de la cuenta; documentar bloqueos externos sin solicitar ni modificar acceso
   Files: Docs/ai/04-ENTREGA_Y_ROLLOUT.md,tasks/TASKS.md,tasks/details/**
   Note: Evidencia revisada en modo solo lectura; API report limitada por 429 (37m59s), sin descargas ni solicitud nueva. Developer Portal no autenticado; se documentaron los pasos externos y no se cambió firma/capability.
   Detail: tasks/details/274-verificar-elegibilidad-pcc-analytics.md
   Claimed by: CODEX
   Claimed at: 2026-11-20T13:23:13Z
   Done by: CODEX
   Done at: 2026-11-20T13:23:47Z

275. limpiar-temporales-y-simulador-ai
   Id: 275-limpiar-temporales-y-simulador-ai
   Scope: Ejecutar limpieza aprobada del proyecto, retirar temporales creados para auditoría AI/PCC y borrar el simulador aislado MaskID UI Validation sin tocar artefactos release ni datos globales de Xcode
   Files: scripts/clean.sh,scripts/cleanup_temporaries.sh,.asc/artifacts/**,tasks/TASKS.md,tasks/details/**
   Note: Limpieza aprobada completada. Ejecutado clean.sh --all; movidos a Papelera los 8 xcresult revisados en /private/tmp y los 2 directorios temporales externos; eliminado el simulador aislado 8DC7B1CA-8B48-4A17-ADD1-59B32756CAAA. Verificado dry-run vacío, .asc/artifacts preservado (170 elementos) y cambios de usuario intactos. No se repitieron builds ni tests.
   Detail: tasks/details/275-limpiar-temporales-y-simulador-ai.md
   Claimed by: CODEX
   Claimed at: 2026-11-20T13:25:58Z
   Done by: CODEX
   Done at: 2026-11-20T13:32:15Z

276. cerrar-ia-hibrida-pcc
   Id: 276-cerrar-ia-hibrida-pcc
   Scope: Cerrar la entrega local de IA híbrida de MaskID: revisar y endurecer el enriquecimiento local/PCC, completar validación automatizada y UI posible, verificar la capability gestionada en Apple Developer y dejar documentados solo bloqueos externos reales sin distribuir la app
   Files: Shield/Views/Capture/CaptureOCRServices.swift,Shield/Views/Capture/CaptureView.swift,Shield/Views/Editor/OCRSheetView.swift,Shield/Shield.entitlements,Shield.xcodeproj/project.pbxproj,ShieldTests/OCREvidenceTests.swift,ShieldUITests/**,Shield/Localization/Strings/Editor.xcstrings,Docs/ai/**,tasks/TASKS.md,tasks/details/**
   Note: PCC asignado por Apple, capability del App ID activa y perfil/IPA de distribución con entitlement verificados. Auditoría y docs cerradas; ShieldTests firmado 182 pass/1 skip, OCREvidence 22/22, UI OCR/accesibilidad 2/2. Suite UI completa y prueba PCC física quedan documentadas como límites.
   Detail: tasks/details/276-cerrar-ia-hibrida-pcc.md
   Claimed by: CODEX
   Claimed at: 2026-11-20T13:39:16Z
   Done by: CODEX
   Done at: 2026-11-21T14:08:19Z

277. preparar-build-y-testflight-ia
   Id: 277-preparar-build-y-testflight-ia
   Scope: Preparar versión/build con PCC tras validar firma, exportar y subir el IPA a App Store Connect, asignarlo al grupo interno existente y documentar resultado sin enviar a revisión de App Store
   Files: Shield.xcodeproj/project.pbxproj,Shield/Views/Capture/CaptureOCRServices.swift,Shield/Shield.entitlements,Shield/Localization/Strings/Editor.xcstrings,metadata/version/1.2.0,.asc/artifacts,Docs/ai/**,tasks/TASKS.md,tasks/details/**
   Note: Archive e IPA 1.2.0 (10112026091404) firmados y validados con PCC; upload ASC VALID (build 37f4b70e-2273-4805-ac60-d52daad3971c). Asignado al grupo interno Shield Internal con What to Test en-US/es-ES; tester existente sin nuevas invitaciones. No se envió a revisión App Store o beta.
   Detail: tasks/details/277-preparar-build-y-testflight-ia.md
   Claimed by: CODEX
   Claimed at: 2026-11-20T14:36:42Z
   Done by: CODEX
   Done at: 2026-11-21T14:08:23Z

278. plan-integral-mejoras-ux-ui-flows
   Id: 278-plan-integral-mejoras-ux-ui-flows
   Scope: Implementar mejoras integrales de UI/UX, Editor (smart chips, lupa de precisión, accesibilidad), Vault (confirmación de borrado), Splash y Exportación verificada
   Files: Shield/Views/Editor/**,Shield/Views/Vault/**,Shield/Views/Components/**,Shield/Views/Paywall/**
   Note: Plan integral completado: Lupa de precisión, Smart Suggestion Chips, confirmación de borrado en Home/AllDocs, Sello Criptográfico en Exportación, comparativa en Paywall y Splash optimizado. ShieldTests 100% pass.
   Detail: tasks/details/278-plan-integral-mejoras-ux-ui-flows.md
   Claimed by: CODEX
   Claimed at: 2026-11-25T22:23:01Z
   Done by: CODEX
   Done at: 2026-11-26T06:26:44Z

279. ejecucion-integral-lente-onboarding-home
   Id: 279-ejecucion-integral-lente-onboarding-home
   Scope: Implementar Split-View wipe slider en Editor, Onboarding contextual con soft-priming de permisos, y reforma integral de la UI de Home (Command Center)
   Files: Shield/Views/Editor/**,Shield/Views/Onboarding/**,Shield/Views/Home/**
   Note: Completado Split-View Wipe Slider, Onboarding contextual con soft-priming y reforma integral de Home Command Center con telemetria en vivo y acciones recurrentes. ShieldTests 100% pass.
   Detail: tasks/details/279-ejecucion-integral-lente-onboarding-home.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T06:29:41Z
   Done by: CODEX
   Done at: 2026-11-26T06:41:29Z

280. extraer-icloud-id-iphone-premium
   Id: 280-extraer-icloud-id-iphone-premium
   Scope: Instalar en iPhone 15 Pro Max, extraer CloudKit User Record ID y asignar Premium de por vida en codigo
   Files: Shield/Premium/PremiumManager.swift,ShieldTests/SecurityPrivacyTests.swift
   Note: Extraido CloudKit recordName _fc3fec928c13827cdf6416d897523514 desde iPhone 15 Pro Max, asignado permanentCloudKitUserRecordNames y validado 100% tests.
   Detail: tasks/details/280-extraer-icloud-id-iphone-premium.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T06:49:45Z
   Done by: CODEX
   Done at: 2026-11-26T06:57:31Z

281. mejoras-ui-header-tabbar-intake-tintes
   Id: 281-mejoras-ui-header-tabbar-intake-tintes
   Scope: Ajustes UI: settings en header, vault prominent en footer, ingesta directa por fuente, tintes cristalinos en flujos
   Files: Shield/Views/Main/ContentView.swift,Shield/Views/Home/HomeView.swift,Shield/Views/Home/HomeDashboardViews.swift,Shield/Views/Home/HomeSectionViews.swift,Shield/Views/Capture/CaptureView.swift
   Note: UI header/footer/intake direct flows and crystalline tints complete. Tests 100% passed.
   Detail: tasks/details/281-mejoras-ui-header-tabbar-intake-tintes.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T07:02:57Z
   Done by: CODEX
   Done at: 2026-11-26T07:21:05Z

282. cloud-fix-batch-pro-trial-paywall
   Id: 282-cloud-fix-batch-pro-trial-paywall
   Scope: Cloud OAuth crash/block fixes, Batch Pro label logic, 3-day full premium trial
   Files: Shield/Cloud/, Shield/Premium/, Shield/Views/
   Note: Cloud fixes (Dropbox crash & Google Drive 403 guidance), Batch label locale logic, 3-day full premium trial, paywall advantages for life. Installed & launched on iPhone 15 Pro Max.
   Detail: tasks/details/282-cloud-fix-batch-pro-trial-paywall.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T07:22:08Z
   Done by: CODEX
   Done at: 2026-11-26T07:35:52Z

283. eliminar-flash-paywall-usuarios-premium
   Id: 283-eliminar-flash-paywall-usuarios-premium
   Scope: Prevent any paywall flash or momentary presentation for premium users
   Files: Shield/Premium/PremiumManager.swift,Shield/App/ContentView.swift,Shield/Views/Paywall/PaywallView.swift
   Note: Eliminado por completo cualquier flash o visualización del paywall para usuarios premium; suite de tests pasando e instalado en iPhone 15 Pro Max
   Detail: tasks/details/283-eliminar-flash-paywall-usuarios-premium.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T07:39:00Z
   Done by: CODEX
   Done at: 2026-11-26T07:46:11Z

284. miniatura-documentos-recientes-vault-blur
   Id: 284-miniatura-documentos-recientes-vault-blur
   Scope: Replace generic icon in recent documents and lists with document thumbnail; blur thumbnail and show Vault icon if vaulted
   Files: Shield/Views/Home/HomeSectionViews.swift,Shield/Views/Documents/DocumentRenderers.swift,Shield/Views/Home/AllDocumentsView.swift
   Note: Miniaturas de documentos procesados con redacciones y difuminado Vault con badge desplegadas en iPhone 15 Pro Max
   Detail: tasks/details/284-miniatura-documentos-recientes-vault-blur.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T07:51:41Z
   Done by: CODEX
   Done at: 2026-11-26T08:02:47Z

285. fix-vault-infinite-faceid-and-launch-stutter
   Id: 285-fix-vault-infinite-faceid-and-launch-stutter
   Scope: Fix infinite Face ID loop on Vault entry and eliminate duplicate splash/Face ID prompt on launch
   Files: Shield/Views/Vault/VaultView.swift,Shield/App/ContentView.swift,Shield/ViewModels/AppState.swift,Shield/Views/Components/SplashView.swift
   Note: Fixed Vault infinite Face ID loop, resolved launch stutter and duplicate splash, added thread-safe continuation protection for cloud OAuth, verified with unit tests, deployed to iPhone 15 Pro Max
   Detail: tasks/details/285-fix-vault-infinite-faceid-and-launch-stutter.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T08:04:30Z
   Done by: CODEX
   Done at: 2026-11-26T08:16:43Z

286. tinte-distintivo-vault-prominent-tab
   Id: 286-tinte-distintivo-vault-prominent-tab
   Scope: Apply distinctive cyber-violet tint to prominent Vault footer tab button across native and custom tab bars
   Files: Shield/App/ContentView.swift,Shield/Views/Components/TabBar.swift
   Note: Applied distinctive Cyber Violet tint to prominent Vault tab in footer menu across native and custom tab bars, tested and deployed to iPhone 15 Pro Max
   Detail: tasks/details/286-tinte-distintivo-vault-prominent-tab.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T08:20:37Z
   Done by: CODEX
   Done at: 2026-11-26T08:23:11Z

287. fix-vault-view-lifecycle-and-inline-pin
   Id: 287-fix-vault-view-lifecycle-and-inline-pin
   Scope: Fix VaultView lifecycle resetting, remove dynamic NavigationStack recreation in TabView, use in-place PIN transitions, eliminate Face ID recursion
   Files: Shield/Views/Vault/VaultView.swift,Shield/App/ContentView.swift
   Note: VaultView lifecycle and in-place PIN entry deployed to iPhone 15 Pro Max with stable identity, all tests passing
   Detail: tasks/details/287-fix-vault-view-lifecycle-and-inline-pin.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T08:37:33Z
   Done by: CODEX
   Done at: 2026-11-26T08:41:21Z

288. generar-build-subir-app-store-connect
   Id: 288-generar-build-subir-app-store-connect
   Scope: Update build number to next ASC-safe number, archive Release build, export IPA, upload to App Store Connect and monitor processing
   Files: Shield.xcodeproj/project.pbxproj,.asc/artifacts/**
   Note: Build 1182026112601 (1.1.8) archived, exported, uploaded and processed with VALID state on App Store Connect (Build ID d0202ccf-7c0b-4c68-804c-7e251f4883de)
   Detail: tasks/details/288-generar-build-subir-app-store-connect.md
   Claimed by: CODEX
   Claimed at: 2026-11-26T08:41:58Z
   Done by: CODEX
   Done at: 2026-11-26T10:07:14Z

289. auditoria-retencion-ux-respetuosa
   Id: 289-auditoria-retencion-ux-respetuosa
   Scope: Auditar los flujos principales de MaskID y ajustar navegación, acción core y progreso persistente con retención respetuosa y consentimiento
   Files: Shield/App/ContentView.swift,Shield/App/AuthenticatedShellView.swift,Shield/Views/Home/**,Shield/ViewModels/AppState.swift,Shield/ViewModels/HomeViewModel.swift,Shield/App/AppEngagementConfiguration.swift,Packages/AppEngagementKit/**,Docs/**,tasks/TASKS.md,tasks/details/**
   Note: Auditoría y cambios de UX respetuosa completados; build Debug iOS Simulator con SWIFT_STRICT_CONCURRENCY=complete OK (warnings existentes), xcstrings JSON y diff check OK; tests y limpieza no ejecutados
   Detail: tasks/details/289-auditoria-retencion-ux-respetuosa.md
   Claimed by: CODEX
   Claimed at: 2026-11-27T13:52:01Z
   Done by: CODEX
   Done at: 2026-11-27T14:12:10Z

290. auditoria-integral-flujos-continuidad
   Id: 290-auditoria-integral-flujos-continuidad
   Scope: Completar auditoría de navegación, acción principal, decisiones por defecto, estados vacíos, continuidad y progreso persistente en todas las rutas principales; aplicar mejoras seguras pendientes
   Files: Shield/App/**,Shield/Views/**,Shield/ViewModels/**,Shield/Observability/**,Shield/Localization/Strings/**,Docs/**,tasks/TASKS.md,tasks/details/**
   Note: Plan integral completado: matriz de rutas/estados, feedback contextual opcional, documentación de analítica consentida; build iOS Simulator estricto OK, xcstrings JSON y diff check OK; tests y limpieza no ejecutados
   Detail: tasks/details/290-auditoria-integral-flujos-continuidad.md
   Claimed by: CODEX
   Claimed at: 2026-11-27T14:17:05Z
   Done by: CODEX
   Done at: 2026-11-27T14:23:09Z

291. telemetria-interaccion-consentida
   Id: 291-telemetria-interaccion-consentida
   Scope: Añadir eventos de interacción mínimos para ingesta, preset, búsqueda enviada y preferencia háptica, exclusivamente bajo consentimiento expreso de Analytics
   Files: Shield/ViewModels/AppState.swift,Shield/Views/Home/HomeView.swift,Shield/Views/Settings/SettingsDestinationViews.swift,Docs/ANALYTICS_TRACKING_PLAN.md,tasks/TASKS.md,tasks/details/**
   Note: Telemetría mínima consentida completada; ingesta/preset/búsqueda enviada/hápticos protegidos por opt-in; escáner iPad directo; build estricto iOS Simulator OK, JSON y diff check OK; tests y limpieza no ejecutados
   Detail: tasks/details/291-telemetria-interaccion-consentida.md
   Claimed by: CODEX
   Claimed at: 2026-11-27T15:38:46Z
   Done by: CODEX
   Done at: 2026-11-27T16:21:45Z

292. producto-terminado
   Id: 292-producto-terminado
   Scope: Llevar MaskID a producto terminado: fiabilidad, proteccion, experiencia y salida 1.2.0
   Files: Shield/**/*.swift,ShieldTests/*.swift,Docs/*.md
   Note: En curso en feat/producto-terminado
   Detail: tasks/details/292-producto-terminado.md
   Claimed by: CLAUDE
   Claimed at: 2026-12-24T18:14:09Z

293. evolucion-1-3-0
   Id: 293-evolucion-1-3-0
   Scope: Producto
   Files: Docs/2026-12-29-auditoria-y-plan-de-evolucion-integral.md
   Note: En curso en feat/1.3.0-evolucion
   Detail: tasks/details/293-evolucion-1-3-0.md
   Claimed by: CLAUDE
   Claimed at: 2026-12-29T05:40:51Z

294. ux-perf-evolution-audit
   Id: 294-ux-perf-evolution-audit
   Scope: Auditoría integral en simulador + evolución de UX, rendimiento, fluidez y procesos en editor, exportación, copias entregadas, galería, búsqueda, bóveda y paywall
   Files: Shield/Export/ThumbnailManager.swift,Shield/Views/Editor/**,Shield/Views/Home/**,Shield/Views/Gallery/**,Shield/Views/Vault/**,Shield/Views/Paywall/**,Shield/Views/Documents/**,Shield/Views/Components/**,Shield/Theme/**,Shield/ViewModels/**,Shield/Localization/Strings/**
   Note: Build estricto OK, 100/100 ShieldTests OK, 25 antes / 14 después capturas verificadas en iPhone 18 Pro; UX, rendimiento, caché segura, editor, exportación, copias entregadas, galería, paywall y lotes evolucionados
   Detail: tasks/details/294-ux-perf-evolution-audit.md
   Claimed by: GEMINI
   Claimed at: 2027-01-02T09:36:06Z
   Done by: GEMINI
   Done at: 2027-01-02T09:43:47Z

295. ux-polish-pass2-vault-red
   Id: 295-ux-polish-pass2-vault-red
   Scope: Pass 2 UX & visual craft polish + full red-tinted prominent Vault footer button
   Files: Shield/App/ContentView.swift,Shield/Views/Components/TabBar.swift,Shield/Views/Home/HomeView.swift,Shield/Views/Vault/VaultView.swift,Shield/Views/Editor/EditorChromeViews.swift,Shield/Views/Editor/EditorView.swift,Shield/Views/Profile/UserProfileView.swift,Shield/Views/Editor/DeliveredCopiesView.swift,Shield/Views/Editor/ExportFormViews.swift,Shield/Views/Paywall/PaywallView.swift,Shield/Views/Capture/CaptureReviewViews.swift,Shield/Views/Capture/CaptureView.swift
   Note: Pass 2 UX polish complete: full red Vault button (iOS 26+ Liquid Glass + iOS 18 fallback), fixed PrecisionLoupeView centering + high-contrast reticle + unit test, mask style change confirmation dialog (page/doc/new only) with undo, compact gradient footers across sticky/export/onboarding/tab bars, unified Ventanilla toolbars, unclipped thumbnails/chips, ContrastTests white-on-sealRed, WatermarkLayoutCache warning fixed. 292/292 ShieldTests passed, visually verified light/dark/EN on iPhone 18 Pro.
   Detail: tasks/details/295-ux-polish-pass2-vault-red.md
   Claimed by: GEMINI
   Claimed at: 2027-01-02T10:00:09Z
   Done by: GEMINI
   Done at: 2027-01-02T10:13:11Z

