# Lanzamiento de MaskID 1.3.1

Build y borrador en App Store Connect (`PREPARE_FOR_SUBMISSION`, publicación manual). Sin enviar a revisión: lo envía el propietario después de probar el build en un iPhone real.

## Estado

1. [x] Versión `1.3.1` / build `10312027010201` en `Shield`, `ShieldShareExtension` y `ShieldWidgetExtension`.
2. [x] Novedades (*What's New*) completadas dentro de la app (`AppRelease.swift` + `SettingsInfo.xcstrings`) y en la ficha de App Store Connect (`metadata/version/1.3.1/{es-ES,en-US}.json`).
3. [x] Tests unitarios (`ShieldTests` + `AppReleaseTests`): **292/292** en la pasada de UX y **5/5** en `AppReleaseTests` para `1.3.1`.
4. [x] Build `10312027010201` (ID `86c397f0-3dfe-48bf-98c6-5cfd672dfed1`) archivado con Xcode 27.3 / SDK iOS 27.3 (`24C60`), exportado, subido (`VALID`, cifrado exento) y asociado al borrador `81706204-c611-4abf-a77f-ce97529a48d0`.
5. [x] Acceso TestFlight confirmado en el grupo interno **`Shield Internal`** (`ba8e0c39-76a7-4f5a-8cbe-32a1b20bfe78`, `Complete: true`) con notas *Qué probar* en `es-ES` y `en-US`.
6. [x] Validación estricta del borrador (`asc validate --strict`): 0 errores y 0 avisos (3 notas informativas estándar: SDK no expuesto por la API, publicación manual y estado de App Privacy no verificable por API).
7. [x] Web `romerodevstudio` actualizada con las novedades de `1.3.1` («llega pronto») y métricas de código desde `main`.
8. [ ] Probar el build en TestFlight en un iPhone real: botón rojo de Bóveda, centrado real de la lupa al arrastrar, diálogo de cambio de estilo y Deshacer, footers con degradado, cámara real, Face ID y VoiceOver (propietario).
9. [ ] Confirmar App Privacy en App Store Connect y enviar a revisión (propietario):
   `asc review submit --app 6790398619 --version-id 81706204-c611-4abf-a77f-ce97529a48d0 --build-id 86c397f0-3dfe-48bf-98c6-5cfd672dfed1 --platform IOS --confirm`

## Artefactos locales conservados

- `.asc/artifacts/MaskID-1.3.1-10312027010201.xcarchive`
- `.asc/artifacts/MaskID-1.3.1-10312027010201.ipa` (`64222768` bytes)
