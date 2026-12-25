# 291-telemetria-interaccion-consentida

- Number: 291
- Slug: telemetria-interaccion-consentida

## Notes

- Añadí `AppState.trackConsentGatedEvent`, que descarta el evento antes de persistirlo localmente o enviarlo si `shield.analyticsConsent` está desactivada.
- Home registra fuente de ingesta (camera/photos/files), preset elegido y búsqueda enviada (solo source=home, sin consulta). Seguridad registra el cambio de hápticos (enabled/disabled). Los eventos no incluyen documentos, OCR, títulos, IDs, nombres ni rutinas.
- Actualicé `Docs/ANALYTICS_TRACKING_PLAN.md` y la matriz de auditoría para describir finalidad, consentimiento y límites de los datos.
- Home en iPad abre el escáner directamente desde el botón de toolbar y registra la fuente bajo consentimiento, igual que la acción inferior y las tarjetas de origen de Home.
- Build Debug iOS Simulator con `SWIFT_STRICT_CONCURRENCY=complete` finalizado con código 0. Xcode mostró solo el aviso no bloqueante del destino genérico. `git diff --check` y JSON de `.xcstrings` correctos. Tests y limpieza no ejecutados.

