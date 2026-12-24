# 289-auditoria-retencion-ux-respetuosa

- Number: 289
- Slug: auditoria-retencion-ux-respetuosa

## Notes

- Revisé el arranque y el shell autenticado en `Shield/App/ContentView.swift`, los accesos de Home/captura, búsqueda y estados vacíos, `DocumentExpiryReminderManager`, la Bóveda, Ajustes > Privacidad, la allowlist de `AppState.trackEvent` y la política de analítica opcional.
- Pillar 1: no se añadió perfilado emocional, de ubicación ni de horarios. Los avisos existentes de caducidad ahora están apagados por defecto, se activan desde Privacidad, usan texto genérico sin título/fecha y eliminan notificaciones pendientes y entregadas al desactivarlos o salir un documento de la Bóveda.
- Pillar 2: añadí una acción «Proteger documento» fija en la parte inferior de Home para iPhone; abre el escáner con un toque. Los accesos de Fotos y Archivos siguen abriendo sus selectores directamente. La revisión y confirmación de exportación permanecen intactas por seguridad.
- Pillar 3: Home sigue siendo la sección inicial y el escáner es el destino predeterminado de la acción principal. El indicador de privacidad ahora se localiza EN/ES y afirma «por defecto»/«opcional», en consonancia con el segundo pase PCC y la analítica consentida.
- Pilares 4 y 5: no se añadieron recompensas aleatorias, flujo infinito ni encadenamiento forzado. Los estados sin documentos y sin resultados ofrecen una salida útil; proteger/exportar/terminar sigue siendo un cierre válido.
- Pilar 6: no se amplió la telemetría. Se mantiene Firebase Analytics desactivada por defecto y limitada a eventos allowlisted; el progreso visible existente son los recuentos de biblioteca y documentos persistidos localmente cifrados.
- El mapeo de los seis pilares, recorrido principal, salidas de estados vacíos y límites de alcance está en `Docs/AUDITORIA_RETENCION_RESPETUOSA_2026-11-27.md`. He actualizado también `Docs/PRIVACY_POLICY_PRODUCT_FACTS.md`.
- Validación inicial: JSON de ambas cadenas `.xcstrings` correcto; `git diff --check` correcto. Build iOS Simulator con `SWIFT_STRICT_CONCURRENCY=complete` terminó con código 0. Emitió advertencias preexistentes en Share Extension, `Components.swift` y una sección no relacionada de `SettingsDestinationViews.swift`; no hubo errores en los cambios nuevos. No ejecuté tests ni limpieza de cachés.

