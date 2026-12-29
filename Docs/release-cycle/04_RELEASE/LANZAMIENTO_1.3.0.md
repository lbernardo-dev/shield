# Lanzamiento de MaskID 1.3.0

Preparado, sin publicar. Cada paso marcado con «permiso» necesita la confirmación del propietario.

## Orden

1. Comprobar en un iPhone real lo pendiente de T15 y T19 (propietario).
2. Subir el build y probarlo con TestFlight (permiso).
3. Subir a App Store Connect los textos de `metadata/version/1.3.0`, el subtítulo de `metadata/app-info` y las 10 capturas por idioma y dispositivo. Retirar los vídeos de la ficha (permiso).
4. Enviar a revisión con publicación manual (permiso).
5. El día de la publicación: publicar la rama `maskid-1.3.0` de la web, ejecutar `tools/sync_live_data.py` y mirar las páginas publicadas (permiso).
6. Publicar los mensajes de abajo en uno o dos canales, no en todos (permiso).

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
