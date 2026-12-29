# Pendiente en MaskID: pantallas comunes del estudio

Pedido por el propietario el 28-12-2026. Lo desarrolla el agente que trabaje en este proyecto.

| Pantalla | Estado (29-12-2026, versión 1.3.0) |
|---|---|
| Novedades tras actualizar | Hecha: `Shield/App/AppRelease.swift` y `Shield/Views/Settings/`. Con pruebas en `AppReleaseTests`. |
| Nueva versión disponible | Hecha: aviso como mucho una vez al día y de nuevo a los 7 días. Con pruebas. |
| El estudio | Hecha: `Shield/Views/Settings/StudioAppsView.swift`. Con pruebas. |

Falta escuchar las tres con VoiceOver en un iPhone real.

## 1. Novedades tras actualizar

- Sale una sola vez, al abrir por primera vez una versión nueva. Nunca en la primera instalación.
- Cabecera animada con el personaje o los elementos de la app, etiqueta con la versión, título grande, de 3 a 5 novedades con icono, título y una frase, y un botón ancho al final.
- Las notas van ligadas a la versión instalada, dentro de la app. Una prueba falla si una versión no tiene notas.
- Referencia: BuzzWatch, `Sources/BuzzWatch/Views/WhatsNewSheet.swift` y `AppReleaseIdentity` en `Sources/BuzzWatch/App/BuzzWatchApp.swift`.

## 2. Aviso de nueva versión disponible

- Hoja baja, de media pantalla, con la app visible detrás. En iPad, hoja centrada.
- Tirador, X arriba a la izquierda, imagen grande centrada, título «Nueva versión disponible», una frase con el nombre y la versión, botón ancho «Actualizar ahora» (abre el App Store) y «Más tarde» debajo. Sin notas de versión.
- Se cierra con la X, con «Más tarde» o deslizando.
- Se consulta el App Store como mucho una vez al día. Si no se actualiza, vuelve a avisar a los 7 días.
- No sale a la vez que Novedades ni en la primera apertura.
- Referencia: BuzzWatch, `Sources/BuzzWatch/Views/StoreUpdateSheet.swift` y `AppStoreUpdateChecker` en `Sources/BuzzWatch/Data/PublicCatalogProvider.swift`.

## 3. El estudio

- Una fila en Ajustes, en el apartado de información, abre la pantalla «El estudio».
- Arriba: logo de RomeroDev, una frase y enlace a `https://romerodevstudio.com`.
- Debajo: las otras apps del estudio con icono, nombre y para qué sirven. Cada una abre su ficha del App Store. La app propia no sale.
- La lista se lee del App Store al abrir la pantalla, nunca escrita a mano: `https://itunes.apple.com/lookup?id=1882861367&entity=software&limit=50&country=<país>&lang=<es_es o en_us>`. Con `lang` los nombres salen en el idioma de la app. No se envía ningún dato de la persona.
- El primer resultado es el desarrollador, no una app: hay que saltarlo. El nombre viene como «App: para qué sirve»; sin dos puntos, se usa la categoría.
- Si falla la red: enlace a `https://apps.apple.com/developer/id1882861367`, nunca una pantalla vacía.
- Referencia: Culmina, rama `feature/studio-apps`, commit `0ef8a46`: `FollowUpPro/FollowUpPro/Features/Settings/StudioAppsView.swift` y `FollowUpProTests/StudioAppTests.swift`.

## 4. Reglas del estudio que también hay que comprobar

- Pie de Ajustes: logo de RomeroDev encima de la versión, enlazado a la web.
- Todos los correos, en la app y en App Store Connect: `support@romerodevstudio.com`. Nunca uno personal.
- La web del estudio tiene que coincidir con cada versión publicada.

## Cómo se hace

- Con el diseño, los componentes, el personaje y todos los idiomas de esta app. De la referencia se copia el comportamiento, no el aspecto.
- Si ya existe una de estas pantallas, se compara con lo de arriba y se cambia solo lo que falte.

## Se acepta cuando

- Hay prueba de: novedades una sola vez, aviso a los 7 días, y lista sin el desarrollador ni la app propia.
- Se ha mirado en iPhone y iPad, claro y oscuro, con texto grande y en cada idioma.
- VoiceOver lee bien cada elemento.

## Límites

Va en la siguiente actualización normal de la app. Este encargo no autoriza a enviar a revisión, a publicar ni a cambiar precios.
Las referencias están en `/Volumes/SSD/DESARROLLO/iOS/BuzzWatch` (rama `feature/1.2`) y `/Volumes/SSD/DESARROLLO/iOS/Culmina`.
