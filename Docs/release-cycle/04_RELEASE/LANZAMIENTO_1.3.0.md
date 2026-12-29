# Lanzamiento de MaskID 1.3.0

Build y ficha en App Store Connect. Sin enviar a revisión: lo envía el propietario después de probar el build.

## Orden

1. [x] Web publicada el 29-12-2026 con el aviso «llega pronto».
2. [x] Borrador 1.3.0 con publicación manual: textos, subtítulo, palabras clave, notas de revisión y 10 capturas por idioma en iPhone 6,9", iPad 13" y iPhone Duo. Sin vídeos. Se retiraron las capturas de 6,1" con el diseño anterior; ese tamaño usa las de 6,9".
3. [x] Build 10302026122901 subido, asociado al borrador y disponible en TestFlight (grupo interno). Validación de la ficha: 0 errores y 0 avisos.
4. [ ] Probar el build con TestFlight en un iPhone real: compra en sandbox, iCloud, VoiceOver y regalo de Pro (propietario).
5. [ ] Comprobar en App Store Connect que las respuestas de privacidad de la app coinciden con `Docs/legal/privacy.html` (propietario).
6. [ ] Enviar a revisión (propietario).
7. [ ] El día de la publicación: quitar el aviso «llega pronto» de la web, ejecutar `tools/sync_live_data.py` y mirar las páginas publicadas (permiso).
8. [ ] Publicar los mensajes de abajo en uno o dos canales, no en todos (permiso).

## Notas para App Review

> MaskID needs no account. New users can protect 3 documents for free, with no day limit; this is an internal trial, not a StoreKit introductory offer, and nothing is charged. After that, the only purchase is MaskID Pro, a non-consumable (`com.romerodev.shield.pro.lifetime.unlock`), with Restore Purchases on the same screen. Saved documents can always be viewed, exported and deleted without buying.
>
> To try it: open the app, skip or finish the three-step introduction, tap “Protect a document”, import any image or PDF, choose a purpose, review the masks and export. The copy appears in Home › Delivered copies. That list is stored encrypted on the device and never leaves it.
>
> The optional second reading uses Apple Private Cloud Compute, sends recognised text only, and asks every time. Analytics is off until the user allows it. Contact: support@romerodevstudio.com.

## Mensajes

**Español, corto**

> ¿Te piden una foto del DNI? Envía solo lo que hace falta.
> MaskID 1.3 tapa lo que sobra según para quién es la copia, y recuerda a quién se la diste. 3 documentos gratis, sin límite de días.

**Español, hotel**

> Un hotel en España no puede pedirte una copia del DNI para el registro de viajeros. Lo dijo la AEPD el 17 de junio de 2025. Qué dar y qué responder: `https://romerodevstudio.com/recursos/copia-del-dni-en-un-hotel/`

**Español, técnico**

> Un rectángulo negro sobre un PDF no borra nada. Selecciona, copia, pega: ahí sigue el texto. Cómo hacerlo bien: `https://romerodevstudio.com/recursos/rectangulo-negro-pdf-no-basta/`

**English, short**

> Asked for a photo of your ID? Send only what they need.
> MaskID 1.3 covers the rest depending on who the copy is for, and remembers who has it. 3 documents free, no day limit.

**English, technical**

> A black box on a PDF deletes nothing. Select, copy, paste: the text is still there. How to do it properly: `https://romerodevstudio.com/en/resources/black-box-pdf-not-enough/`

No usar las piezas de `Marketing/30-Day-Social-Campaign` sin revisarlas: enseñan el diseño y la oferta anteriores.

## Ficha

- Capturas nuevas con el tema base, sin vídeos.
- Página personalizada para DNI y alquiler: usar las capturas 1, 2 y 3 y el texto promocional de alquiler. Se crea después de publicar la 1.3.0.
- Texto promocional para esa página: «Alquila sin enviar tu DNI entero: tapa la foto, la firma y la dirección, y escribe para qué agencia es la copia.» / “Rent without sending your whole ID: cover the photo, signature and address, and write which agency the copy is for.”

## Medición

Anotar el día de la publicación y 30 días después, con datos de App Store Connect y RevenueCat: visitas a la ficha, descargas, conversión de visita a descarga, compras por descarga, reembolsos y posición de «tapar dni», «ocultar datos dni», «censurar pdf», «redact pdf» y «redact id». Comparar con la línea base de la sección 6 del plan. Si la conversión baja, volver primero a las capturas, no al precio.
