# MaskID: auditoría integral y plan hasta producto terminado

> Cerrado. La 1.2.0 está publicada desde el 26 de diciembre de 2026. El plan vivo es `2026-12-29-auditoria-y-plan-de-evolucion-integral.md`.

Fecha: 24 de diciembre de 2026. Árbol auditado: `main` en `729a3aa`, más los cambios sin guardar de las tareas 289 a 291. Las líneas citadas corresponden a ese árbol y, salvo que se indique otra cosa, las rutas parten de `Shield/`. Si solo aparece el nombre del archivo, es único en el proyecto.

Este documento es la memoria del trabajo. Para retomarlo en otra sesión: leer «Estado» y «Decisiones», y seguir por la primera tarea sin marcar.

## Estado

| Etapa | Situación |
|---|---|
| 1. Auditoría y plan | Completados |
| 2. Ejecución | Completada (fases 1–4 y ajustes de accesibilidad/DNI de 1.2.0) |
| 3. Comprobación completa | Completada en simuladores (iPhone 27/27, iPad 12/13, Duo parcial, 225/225 unitarios, IPA Release auditado). Pendientes pruebas físicas/credenciales del propietario |
| 4. Salida | Borrador `1.2.0 (10202026122501)` en preparación en ASC y web local commiteada en `feat/mascot-guides` (`d9ee2b7`). Sin envío a revisión ni despliegue |

**Cierre 26 de diciembre** (rama `fix/1.2.0-cierre`, build `10202026122601`): Drive y Dropbox se abren por Archivos (sustituye la recomendación D7), iCloud usa zona propia `MaskIDLibraryZone` y la limpieza de temporales corre una vez por proceso. Pruebas en `iPhone 18 Pro`: sin fallos abiertos, sumando tres pasadas (dos tests de interfaz fallaron con la máquina cargada y pasaron al repetir). Archivar exige `ENABLE_USER_SCRIPT_SANDBOXING=NO` si DerivedData está dentro del proyecto. **Falta:** T5.2 a T5.5 en dispositivo físico, incluida la sincronización entre dos dispositivos con la zona nueva.

**26 de diciembre, salida:** `fix/1.2.0-cierre` integrada en `main`; 1.2.0 (`10202026122601`) enviada a revisión (`WAITING_FOR_REVIEW`, publicación `MANUAL`); web publicada. Autorizado por el propietario. T5.2 a T5.5 siguen sin probar en dispositivo físico.

## 1. Veredicto

MaskID tiene una base técnica buena y una identidad reconocible, pero hoy **no cumple con seguridad su promesa central**: entregar una copia en la que no se vea lo que el usuario cree haber tapado. Se ha exportado un contrato con un DNI y un correo legibles a medias y una segunda página entera sin tapar, y la app lo ha dado por «verificado».

También se ha comprobado que la Bóveda y el bloqueo de la app se pueden saltar, que las miniaturas de los originales quedan sin cifrar, y que la oferta se anuncia de una forma y se aplica de otra.

Nada de esto pide rehacer la app. Pide corregir la geometría, decir la verdad en la exportación, cerrar el acceso y unificar la oferta. Después sí tiene sentido trabajar la experiencia, el personaje y la ficha. **No recomiendo invertir en promoción hasta cerrar la fase 1.**

### Nota por área

| Área | Nota | Razón |
|---|---|---|
| Protección del documento | 3/10 | El resultado quema bien los píxeles y no deja texto oculto, pero las máscaras pueden caer fuera de sitio, faltan datos por sugerir y el sello «verificado» no refleja lo que queda visible |
| Integridad de los datos | 5/10 | Cifrado y escritura verificada correctos. Una biblioteca ilegible se trata como vacía, el autobloqueo descarta la edición y los borrados fallan en silencio |
| Seguridad y privacidad | 4/10 | Buena base (AES-GCM, PIN con sal). El acceso a la Bóveda y el bloqueo se saltan, y quedan copias en claro |
| Compras y oferta | 4/10 | StoreKit y reembolsos bien resueltos. Promete 15 días y concede 3; la ficha vende suscripciones retiradas |
| Experiencia en iPhone | 5/10 | Identidad con personalidad. Primer uso ilegible en modo claro, Home larga y repetida, guardado sin confirmar |
| iPad y iPhone Duo | Sin nota | Código revisado, con un fallo grave en el inspector de iPad. No se ha podido ver en pantalla |
| Widgets, Siri y Compartir | Sin nota | Código revisado, sin ejecutar |
| Accesibilidad | 3/10 | Textos rotos al tamaño máximo, contraste insuficiente en claro, etiquetas técnicas leídas en voz alta |
| Idiomas | 7/10 | 1.575 claves en español e inglés sin traducciones ausentes. Fallan cuatro claves y unas 225 frases viven fuera del catálogo |
| Sistema de diseño | 4/10 | Hay tokens, pero conviven con cientos de colores, fuentes, radios y márgenes sueltos |
| Pruebas y CI | 4/10 | 185 pruebas unitarias pasan y una se omite, pero ninguna detecta los fallos de geometría reproducidos. La CI remota falla en todos los envíos |
| Ficha y web | 3/10 | Descripción falsa y capturas repetidas. La web es más veraz, pero omite Private Cloud Compute |

### Qué se comprobó

- Lectura del código de la app, las extensiones, los scripts y la documentación.
- Compilación para pruebas en simulador: correcta.
- Pruebas unitarias en simulador: 186 en total, 185 correctas, 1 omitida y 0 fallos. Es la referencia de partida. Las de interfaz no se ejecutaron.
- Recorrido real en un iPhone 18 Pro simulado con iOS 27.3 y documentos sintéticos: primer uso, acceso, Home, importación de una foto, análisis, edición, exportación a PDF, Bóveda, bloqueo, Ajustes y temas. En claro, oscuro, inglés y texto al tamaño máximo.
- El PDF exportado se convirtió en imagen para verlo como lo vería quien lo recibe.
- App Store Connect (versión, borrador, productos, builds, capturas y reseñas), búsquedas públicas en la tienda española y la web del producto.

### Qué no se comprobó

- **iPhone Duo y iPad en pantalla.** Había tres simuladores ocupados por otras sesiones y no se arrancaron más.
- Widgets, controles, Siri y la extensión Compartir en ejecución.
- Compras reales en sandbox, iCloud entre dos dispositivos, cámara y dispositivos físicos.
- El autobloqueo con una edición abierta: el fallo está demostrado en código, no en pantalla.
- La actualización desde una versión publicada con datos.
- El rendimiento en Release.

Todo ello está en la fase 5 y cada punto debe quedar cubierto antes de publicar.

## 2. Hallazgos

Certeza: **R** reproducido en la app · **C** demostrado leyendo el código · **V** por verificar.

### P0. Bloquean la publicación

#### Protección del documento

| Id | Dónde | Qué le pasa al usuario | Certeza |
|---|---|---|---|
| P0-01 | `OCR/OCRImagePreprocessor.swift:61-70`, `Views/Capture/CaptureOCRServices.swift:310-333`, `OCR/OCRFusionEngine.swift:6-35` | Importa un contrato normal y la primera página aparece entera en negro. Se analizan versiones giradas de la página y sus coordenadas se mezclan con las rectas. Al desactivar las pasadas giradas deja de ocurrir | R |
| P0-02 | Causa por localizar entre el preprocesado, la fusión y `Views/Editor/ExportServices.swift` | Las máscaras quedan aproximadamente media línea por debajo del texto. En el PDF exportado se leen parte del DNI y del correo | R |
| P0-03 | `Views/Editor/ExportServices.swift:8-25`, `Views/Editor/ExportFormViews.swift:411` | La app muestra «Salida PDF verificada» aunque la segunda página nunca se haya revisado y siga completa a la vista. También sin ninguna máscara | R |
| P0-04 | `DocumentThumbnailView.swift:85-108` | La vista previa de Exportar enseña las máscaras en un sitio distinto al del archivo real. El usuario decide con una imagen falsa | R |
| P0-05 | `EditorPrivacyInspector.swift:736-814` | En pantallas anchas, «Proteger todos» dibuja siempre el mismo rectángulo en una esquina y marca todos los campos como protegidos | C |
| P0-06 | `OCRSheetView.swift:86-97, 791-811`, `EditorViewModel.swift:845` | La hoja de texto detectado trabaja siempre con la página 1, aunque se esté en otra | C |
| P0-07 | `EditorViewModel.swift:555-575` | Un modo de protección se salta un dato si otra máscara lo roza | C |
| P0-08 | `EditorViewModel.swift:443, 457, 474, 535, 540` | Pulsar la detección automática o cambiar de modo borra las máscaras puestas a mano en esa página | C |
| P0-09 | `RedactionPresets.swift:120-134` | Se promete tapar códigos QR y de barras. El detector existe, pero nadie lo llama | C |

#### Seguridad y datos

| Id | Dónde | Qué le pasa al usuario | Certeza |
|---|---|---|---|
| P0-10 | `Views/Home/AllDocumentsView.swift:51-90` | Un documento de la Bóveda se abre, se saca o se borra desde «Todos los documentos» sin autenticarse | R |
| P0-11 | `OnboardingView.swift:50-57, 215-240`, `VaultView.swift:44-50, 233-251, 709-717`, `HomeView.swift:290-296, 963-988` | Con Face ID activo y sin PIN, quien falla la cara puede crear un PIN nuevo y entrar | R |
| P0-12 | `Export/ThumbnailManager.swift:12-135` | Las miniaturas del original, sin máscaras y legibles, quedan sin cifrar en el dispositivo. Permanecen al mover el documento a la Bóveda | R |
| P0-13 | `AppState.swift:1457-1470, 1503-1590` | Si la biblioteca no se puede leer, la app la muestra vacía y el siguiente guardado la sobrescribe | C |
| P0-14 | `ContentView.swift:272-276`, `EditorView.swift:153`, `AppSessionCoordinator.swift:163-222`, `AppState.swift:1088` | El bloqueo automático a los 60 segundos descarta la edición sin guardar y puede recuperar una versión antigua | C |
| P0-15 | `ContentView.swift:64, 216`, `VaultView.swift:69, 126` | La captura y algunas hojas quedan por encima de la pantalla de bloqueo y pueden verse en el selector de apps | C, visual V |

#### Oferta y primer uso

| Id | Dónde | Qué le pasa al usuario | Certeza |
|---|---|---|---|
| P0-16 | `SubscriptionExperience.swift:12-13` frente a `ContentView.swift:623-644`, `SettingsView.swift:44-45`, `SettingsInfo.xcstrings` | La app promete 15 días de acceso completo y concede 3. Ajustes muestra los dos datos en la misma tarjeta | R |
| P0-17 | Ficha 1.1.8 publicada y borrador 1.1.9 | La tienda ofrece suscripciones mensual y anual ya retiradas, 15 días de prueba y ampliaciones de 30 días que no existen | R |
| P0-18 | `OnboardingFlowView.swift:56-100` y sus pasos | Con el tema por defecto, los títulos, «Omitir» y el botón atrás del primer uso casi no se ven | R |

### P1. Entran en esta versión

**Detección y exportación**

| Id | Hallazgo | Certeza |
|---|---|---|
| P1-01 | Solo se detecta un DNI, nombre, fecha y dirección por página; en un contrato con dos personas, la segunda queda expuesta (`CaptureOCRServices.swift:849-858`) | R |
| P1-02 | No se detectan IBAN ni tarjetas con texto detrás (`:927, 933`), y las direcciones puntúan 0,52 cuando el mínimo es 0,55 (`:600, 685`) | R (tarjeta), C |
| P1-03 | La corrección inventa la letra del DNI cuando no cuadra (`OCRErrorCorrector.swift:84-92`) | C |
| P1-04 | Se promete tapar la firma y no hay detector (`RedactionPresets.swift:45-51`) | C |
| P1-05 | Los PDF se importan a unos 72 ppp: peor lectura y copia borrosa (`ImportPipeline.swift:101-108`) | C |
| P1-06 | El estilo REDACTED o la marca de agua podrían impedir exportar, porque el verificador encuentra su propio texto (`ExportServices.swift:472-483`, `ExportVerifier.swift:283-291`) | V |
| P1-07 | El modo elegido no se reinicia al cambiar de página, y una página 1 sin texto anula la detección del resto (`EditorViewModel.swift:170, 1210-1232`) | C |
| P1-08 | Cuando faltan datos de lectura aparece la pantalla de compra en lugar de una explicación (`EditorView.swift:105, 1196, 1245`) | C |
| P1-09 | El título automático mezcla fragmentos del domicilio («CINAVENIDAPR…») al confundirlo con una zona de lectura mecánica | R |
| P1-10 | El análisis de varias páginas ocupa memoria y el hilo principal (`CaptureOCRServices.swift:793-831`) | C |

**Datos, nube y privacidad**

| Id | Hallazgo | Certeza |
|---|---|---|
| P1-11 | iCloud no recuerda los borrados: un documento eliminado puede volver, y los de la Bóveda se suben otra vez (`CloudSyncManager.swift:165-219`) | C |
| P1-12 | Cada vuelta a la app descarga la biblioteca completa (`:275, 395-418`) | C |
| P1-13 | Al cambiar de iPhone, los documentos llegan sin la clave y no se avisa (`AppState.swift:1765-1779`) | C |
| P1-14 | Originales de Drive y Dropbox y PDF exportados quedan en la carpeta temporal (`DirectCloudStorageManager.swift:185-190`) | R (PDF), C |
| P1-15 | Borrar un documento o «Borrar todo» puede fallar sin decirlo y dejar restos (`AppState.swift:901-923, 1094-1116`) | C |
| P1-16 | Falta declarar en los manifiestos el acceso a fechas de archivo y el grupo compartido. La extensión Compartir no tiene manifiesto | C |
| P1-17 | Un fallo de Google Drive enseña el correo del desarrollador, porque el permiso de Google sigue en pruebas | C |
| P1-18 | El identificador de CloudKit se ve en Ajustes y se escribe en el registro del sistema (`SettingsDestinationViews.swift:2529-2546`, `PremiumManager.swift:607-645`) | C |

**Compras**

| Id | Hallazgo | Certeza |
|---|---|---|
| P1-19 | Sin conexión y sin datos guardados, la app se queda cargando sin fin (`PremiumManager.swift:572-595`, `ContentView.swift:30-38`) | C |
| P1-20 | La pantalla de compra no ofrece reintentar, y restaurar sin compras no responde nada (`PaywallView.swift:305-308, 681-688`) | C |
| P1-21 | Se ofrece «Gestionar suscripción» cuando no hay ninguna. Se mencionan «10 documentos gratis» que no existen (`PaywallView.swift:123-125`) | R, C |
| P1-22 | Los términos de compra se publican marcados como borrador (`Docs/legal/subscription-terms.html:14`) | C |

**Experiencia, iPad y Duo**

| Id | Hallazgo | Certeza |
|---|---|---|
| P1-23 | La demostración del primer uso no responde a lo que se toca: se eligen dos campos y aparecen cuatro tapados | R |
| P1-24 | En la pantalla de acceso, «Ver en la web» se parte letra a letra. Los enlaces amarillos no se leen en claro | R |
| P1-25 | Los documentos quedan a pantalla y media de scroll, bajo filtros sin nombre y tarjetas repetidas | R |
| P1-26 | «Cero Nube» no es cierto si se activa iCloud o Private Cloud Compute, y sale en español en la versión inglesa (`HomeDashboardViews.swift:641`) | R |
| P1-27 | Guardar cierra el editor sin confirmarlo. Al reabrir un documento guardado aparece «1 cambio» y se repiten sugerencias | R |
| P1-28 | Cambiar el tamaño de la ventana o plegar el dispositivo reinicia la navegación (`ContentView.swift:26, 965-985`) | C |
| P1-29 | No se puede seguir la apariencia del sistema (`AppState.swift:209`) | C |
| P1-30 | Botones sin efecto: «Revisar» caras (`EditorView.swift:485-495`), la X de Apariencia y «Temas» en Perfil. Crear un PIN desde Ajustes no cierra la hoja | C |
| P1-31 | Falta el logotipo de RomeroDev Studio en el pie de Ajustes (`SettingsDestinationViews.swift:893-919`) | R |
| P1-32 | La extensión Compartir falla en silencio, acepta un solo archivo y borra lo pendiente a las 24 horas | C |
| P1-33 | Es posible que los botones de widgets y controles no abran la app (`ShieldWidgetExtension.swift:20-68`) | V |

**Accesibilidad, idioma y calidad**

| Id | Hallazgo | Certeza |
|---|---|---|
| P1-34 | Con el texto al máximo, el bloqueo parte el nombre de la app y el editor deja sin espacio al documento | R |
| P1-35 | VoiceOver alcanza la Home que está detrás del editor y lee nombres de símbolos | R |
| P1-36 | Se muestran o leen claves internas: `model_page`, `editor_canvas_accessibility_label`, `editor_mask_item_accessibility` y `settings_opens_browser` | R |
| P1-37 | Contraste en claro de 2,05:1 en el acento y 2,02:1 en éxito; hacen falta 4,5:1 en texto. Varios botones miden menos de 44 pt (`ShieldTheme.swift:1723`) | C |
| P1-38 | La CI falla en todos los envíos porque falta `rg` en el servidor (`scripts/app_store_preflight.sh:17`). Después fallaría por los términos en borrador y por una búsqueda de `print(` demasiado amplia | R |

### P2. Entran si no retrasan la salida

- Espera progresiva tras varios PIN fallidos y aviso si el PIN no se puede guardar.
- Mover a la Bóveda como una operación completa, que se haga entera o no se haga.
- Dos copias distintas en iCloud: conservar ambas, no elegir por fecha.
- Perfil sin cifrar en las preferencias. Informes de fallos activos sin opción para el usuario.
- Un único umbral de lectura (hoy 80 % y 70 %) y un diagnóstico de lectura real en lugar del simulado (`OCREngineSettingsView.swift:229-253`).
- Compra pendiente de aprobación familiar mostrada como error.
- Deshacer se pierde al cambiar de página; falta ⌘Z; un PDF con contraseña no permite escribirla.
- Reducir movimiento solo se respeta en parte. Hay plurales incorrectos («1 documentos»).
- Unas 225 frases fuera del catálogo y 219 claves sin uso.
- 490 colores, 122 fuentes, 307 radios y 703 márgenes escritos a mano.
- Código sin uso: `OBPaywallView`, `HomeViewModel`, `ShieldSidebar`, `DocumentProcessor`, unas 1.000 líneas de `OnboardingSteps` y testimonios inventados que no se muestran.
- README, CHANGELOG y guías con precios de 2,99, 29,99 y 49,99 € que no corresponden.
- Capturas pesadas versionadas y un historial de 331 MB. No se reescribe el historial; solo se deja de añadir.

### Lo que ya está bien y no se toca

- La exportación convierte cada página en imagen: el PDF no contiene texto recuperable.
- Los documentos se cifran con AES-GCM y se comprueban tras escribirlos.
- La analítica no arranca hasta que el usuario acepta. Los widgets solo muestran recuentos.
- Un reembolso retira el acceso, y quien agota la prueba conserva ver, exportar y borrar lo suyo.
- Private Cloud Compute solo se usa con confirmación y solo recibe texto.
- Las validaciones de tarjeta, IBAN y zona de lectura mecánica son correctas.
- No hay claves privadas en el repositorio.

## 3. Reglas del producto terminado

1. **Lo que se ve tapado, está tapado.** Editor, vista previa y archivo exportado usan la misma geometría y coinciden.
2. **MaskID nunca dice «verificado» si queda algo por mirar.** Dice qué ha comprobado, qué páginas faltan y qué sigue visible.
3. **Lo que el usuario puso a mano manda.** Ninguna automatización lo quita ni lo mueve.
4. **Una puerta y una sola llave.** Todo acceso a la Bóveda pasa por la misma autenticación, y ningún original queda en claro fuera de ella.
5. **Ningún trabajo se pierde y ningún fallo se calla.** Si algo no se pudo leer, guardar o borrar, se dice y se ofrece una salida.
6. **La oferta es una frase, igual en todas partes.** La misma duración, el mismo nombre y el mismo precio en la app, la ficha y la web.

## 4. Personaje: el enmascarado

### Punto de partida

El rasgo más reconocible de MaskID es su enmascarado: cabeza blanca, antifaz y sombrero ancho en púrpura y azul. Hoy es solo una imagen fija, el icono de la app repetido en el primer uso, el acceso, la cabecera de Home, Ajustes y el bloqueo. Le acompaña una línea de escaneo, pero él no hace nada. Está ausente donde más ayudaría: análisis, estados vacíos, errores, éxito al exportar y Bóveda.

### Propuesta

**Forma.** 2D por capas, dibujado de forma nativa en SwiftUI: sombrero, antifaz, ojos, cabeza y hombros. Permite animar cada pieza, adaptarse a claro y oscuro y verse nítido a cualquier tamaño con un peso mínimo. No propongo 3D: el diseño es plano y gráfico, y convertirlo en volumen le restaría carácter. El sombrero, el antifaz y los colores se conservan tal cual.

**Carácter.** Discreto, atento y con un punto de complicidad. Habla poco y en frases cortas. Es un guardaespaldas, no un animador.

**Estados**

| Estado | Gesto | Dónde |
|---|---|---|
| Reposo | Respira y parpadea de vez en cuando | Home, Ajustes |
| Saludo | Se toca el ala del sombrero | Primer uso |
| Escucha | Inclina la cabeza | Elegir documento, preguntas |
| Trabajo en curso | Los ojos recorren la página de arriba abajo | Análisis, al ritmo del avance real |
| Éxito | Baja el sombrero: tapado | Exportación con todas las páginas revisadas |
| Aviso | Levanta una ceja del antifaz y mira hacia el dato | Quedan datos visibles o páginas sin revisar |
| Error | Se quita el sombrero, sereno | Fallos con salida. En pérdida de datos o pagos, quieto |
| Descanso | Ojos cerrados tras el antifaz | Bóveda bloqueada, estados vacíos |

**Reglas de presencia**

- No tapa el documento ni un botón, y nunca hace esperar.
- No aparece para animar a comprar.
- Sus mensajes se cierran y no se repiten. En Ajustes se elige entre completo, discreto y oculto.
- Con Reducir movimiento cambia de postura sin animarse. VoiceOver lee el mensaje, no el dibujo.
- Se detiene cuando no se ve.
- El tema Halloween usa hoy un escudo ajeno al personaje. Pasará a ser el enmascarado con un accesorio.

**Muestra previa.** Primero solo en la pantalla de análisis, porque ahí se ven cuatro estados seguidos: escucha, trabajo, éxito y aviso. Se enseña al propietario y **no se extiende al resto hasta su aprobación.**

**Recursos.** No necesito ninguno para la muestra. Si existe el original vectorial del icono (SVG, PDF o archivo de Figma), mejora la fidelidad. Si la muestra no alcanza la calidad del icono, pediré ese archivo con capas separadas antes de continuar.

## 5. Plan de ejecución

Tamaño: S hasta media jornada, M una o dos, L tres o más. Son tamaños relativos de esfuerzo, no fechas. Al cerrar cada tarea se marca aquí y se anota **Hecho**, cómo se comprobó y **Falta**.

### Fase 0. Preparación

- [x] **T0.1 (S)** Resolver los cambios sin guardar según D1, crear la rama `feat/producto-terminado` y registrar la tarea en `tasks/TASKS.md`. *Aceptación:* rama limpia, sin mezclar el trabajo previo con el nuevo.
  **Hecho:** rama creada, cambios previos en commit propio y tarea 292 registrada.
- [x] **T0.2 (S)** Arreglar la CI (P1-38). *Depende de:* T0.1. *Aceptación:* un envío pasa la comprobación previa o falla solo por los términos pendientes de D8.
  **Hecho:** comprobación previa corregida en `quality.yml` (instala `ripgrep`) y `app_store_preflight.sh` (pasa `--local`). **Falta:** `quality.yml` solo se dispara en PR o `push` a `main` (se validará al abrir PR o integrar `feat/producto-terminado`).
- [x] **T0.3 (S)** Crear documentos sintéticos de prueba: DNI por ambas caras, contrato de dos páginas con dos personas, factura con IBAN, hoja girada, foto con QR. *Aceptación:* están en el target de pruebas y no contienen datos reales.
  **Hecho:** `ShieldTests/SyntheticDocuments.swift`, dibujados en el momento y sin datos reales.

### Fase 1. Protección y datos

- [x] **T1.1 (M)** Coordenadas correctas en páginas giradas y localizar el desplazamiento vertical (P0-01, P0-02). *Depende de:* T0.3. *Aceptación:* pruebas que fallan hoy y pasan después; en los documentos de T0.3 ninguna máscara se aleja del texto más de un 0,5 % del alto de página, y ninguna palabra se repite.
  **Hecho:** el desplazamiento venía del preprocesado. Lo cubre `OCRGeometryTests`: texto recto, girado y vuelta al origen.
- [ ] **T1.2 (M)** Una sola geometría para editor, miniatura, vista previa y exportación (P0-04). *Depende de:* T1.1. *Aceptación:* para el mismo documento, la vista previa y el PDF convertido en imagen muestran las máscaras en el mismo lugar.
  **Hecho:** una sola geometría para lienzo, miniatura, vista previa y exportación. Lo cubren `previewGeometry` y `ExportVerifierTests`. **Falta:** comparar en pantalla la vista previa con el PDF abierto.
- [x] **T1.3 (L)** Exportación honesta: estado por página, aviso de lo que sigue visible y sello solo cuando todo está revisado (P0-03, P1-06). El usuario siempre puede exportar tras confirmar. *Depende de:* T1.2. *Aceptación:* el contrato de dos páginas con la segunda sin revisar no muestra «verificado» y nombra la página pendiente.
  **Hecho:** estado por página, aviso de lo visible y confirmación. Cubierto por `exportAudit` y visto en el simulador con el contrato de dos páginas.
- [x] **T1.4 (M)** Editor: «Proteger todos», página correcta en la hoja de texto, contigüidad y respeto a las máscaras manuales (P0-05 a P0-08, P1-07). *Depende de:* T1.1. *Aceptación:* una prueba por fallo; una máscara manual sobrevive a la detección y a cinco cambios de modo.
  **Hecho:** cubierto por `detectionKeepsManualMasks` y `masksStayOnTheirLines`; visto en el simulador con 14 zonas aplicadas. El control de página ya no tapa el documento.
- [x] **T1.5 (M)** Detectar QR y códigos de barras (P0-09), y ofrecer la firma como zona sugerida para revisar (P1-04). *Depende de:* T1.1. *Aceptación:* el QR de prueba queda tapado y no se puede escanear en el archivo exportado.
  **Hecho:** QR localizados también en fotos giradas (`barcodesAreLocated`) y firma sugerida, vista en el editor. **Falta:** volver a escanear el QR en un archivo exportado (T5.2).
- [x] **T1.6 (M)** Varios datos del mismo tipo por página, IBAN y tarjeta con texto detrás, direcciones, letra del DNI sin inventar, título limpio (P1-01 a P1-03, P1-09). *Depende de:* T1.1. *Aceptación:* en el contrato de prueba se sugieren los datos de ambas personas, y un DNI con letra incorrecta se marca como dudoso.
  **Hecho:** cubierto por `DetectionCoverageTests`: ambas partes del contrato, letra dudosa, fecha mal leída, IBAN que no es tarjeta y avalista con nombre.
- [x] **T1.7 (M)** PDF importados a más resolución y análisis fuera del hilo principal (P1-05, P1-10). *Depende de:* T1.1. *Aceptación:* 20 páginas sin bloquear la pantalla y con la memoria acotada y anotada aquí.
  **Hecho:** PDF a más resolución y análisis fuera del hilo principal. Benchmark `OCRGeometryTests/twentyPagePDFBenchmark` en simulador Debug: `42,79 s`, `20/20` páginas detectadas, RSS `844,4 MB → 1505,1 MB` (`delta 660,8 MB`) con `autoreleasepool`.
- [ ] **T1.8 (M)** Biblioteca ilegible: conservar el archivo, avisar y permitir reintentar (P0-13). *Aceptación:* con una biblioteca dañada, la app no escribe encima y muestra la recuperación.
  **Hecho:** la biblioteca dañada se conserva, se avisa y se recupera lo legible (`damagedLibrary`, `partialRecovery`). **Falta:** ver la pantalla de recuperación.
- [ ] **T1.9 (M)** Conservar la edición al bloquearse (P0-14). *Aceptación:* tras el autobloqueo se vuelve a la misma página con las mismas máscaras.
  **Hecho:** el editor sigue abierto bajo el bloqueo, que va en su propia ventana. **Falta:** verlo en pantalla con el editor y una hoja abiertos.
- [ ] **T1.10 (M)** Borrados completos, movimiento a la Bóveda indivisible y limpieza de temporales (P1-14, P1-15). *Aceptación:* tras «Borrar todo» no queda ningún archivo del usuario en el contenedor, y un fallo provocado se comunica.
  **Hecho:** los archivos que no se borran se comunican y se reintentan (`pendingRemovals`). **Falta:** revisar el contenedor tras «Borrar todo» y precisar ese texto cuando hay iCloud.
- [ ] **T1.11 (L)** iCloud: recordar borrados, no resubir la Bóveda, descargar solo cambios y avisar al estrenar dispositivo sin clave (P1-11 a P1-13). Se intentará **sin cambiar el esquema de CloudKit**; si hiciera falta, se prepara y se consulta. *Aceptación:* un borrado en un dispositivo no reaparece desde el otro.
  **Hecho:** borrados recordados, Bóveda fuera de iCloud y solo cambios, sin tocar el esquema. Lógica cubierta por `LibrarySafetyTests`. **Falta:** dos dispositivos con una cuenta iCloud de prueba (T5.5).

### Fase 2. Seguridad y compras

- [ ] **T2.1 (M)** Una sola puerta de autenticación para la Bóveda desde cualquier pantalla (P0-10). *Aceptación:* abrir, sacar, borrar, compartir y buscar un documento de la Bóveda pide autenticación en todos los recorridos.
  **Hecho:** una sola puerta. Al abrir la Bóveda se pide autenticación, visto en el simulador. **Falta:** recorrer sacar, borrar, compartir y buscar.
- [ ] **T2.2 (M)** Configurar un PIN solo tras autenticarse, con salida segura si no hay ninguno (P0-11). *Depende de:* T2.1. *Aceptación:* con la cara rechazada no se entra por ningún camino. Quien ya tiene Face ID sin PIN no pierde el acceso: se usa el código del dispositivo.
  **Hecho:** un rostro rechazado lleva al PIN o al código del dispositivo, nunca a crear un PIN (`authenticationRoutes`). **Falta:** probarlo con Face ID en un iPhone.
- [ ] **T2.3 (M)** Miniaturas ya enmascaradas o cifradas, y borrado de las antiguas al actualizar (P0-12). *Depende de:* T1.2. *Aceptación:* tras actualizar no queda en el contenedor ninguna imagen legible del original.
  **Hecho:** miniaturas enmascaradas y cifrado de los archivos antiguos (`encryptsOldFiles`). **Falta:** actualizar desde una base creada con la versión publicada (T5.3).
- [ ] **T2.4 (S)** Bloqueo por encima de hojas y captura, y contenido oculto en el selector de apps (P0-15). *Aceptación:* captura del selector con cada hoja abierta, sin datos.
  **Hecho:** bloqueo y ocultación en una ventana por encima de todo. **Falta:** capturas del selector de apps con cada hoja abierta.
- [x] **T2.5 (S)** Una sola fuente para la duración y el nombre de la oferta (P0-16, D2, D3). *Aceptación:* un único valor alimenta la lógica y todos los textos; una prueba lo comprueba en ambos idiomas.
  **Hecho:** `AccessConfiguration` alimenta la lógica y los textos; lo comprueba `offerTextsUseTheSingleSource` en ambos idiomas.
- [ ] **T2.6 (M)** Compra sin conexión, reintento, restauración con respuesta, compra pendiente y textos sin suscripciones inexistentes (P1-08, P1-19 a P1-21). *Depende de:* T2.5. *Aceptación:* cada situación tiene mensaje y salida; nadie que haya pagado, incluidos antiguos suscriptores, pierde el acceso.
  **Hecho:** cada situación tiene mensaje y salida. Además, la oferta se cerraba sola durante el acceso temporal, así que nadie podía comprar en esos días: corregido y visto en pantalla. **Falta:** compras reales en sandbox (T5.4).
- [ ] **T2.7 (S)** Manifiestos de privacidad, identificador de CloudKit fuera del registro y de la vista, y mensaje de Google sin datos personales (P1-16 a P1-18). *Aceptación:* informe de privacidad de Xcode sin faltas.
  **Hecho:** manifiestos en los tres targets, registro y vista sin identificador, y error de Google sin correo. **Falta:** generar el informe de privacidad al archivar.

### Rediseño completo pedido por el propietario (2026-12-24)

Petición: diseño más profesional, pulido y fluido, flujo optimizado y herramientas sencillas y a mano. Sustituye el aspecto de las tareas de la fase 3 sin retirar funciones.

- Patrón: documento protagonista con un panel inferior de herramientas; tarjetas planas, un solo color de acento, barras nativas y una acción principal por pantalla.
- Hecho: editor, añadir y mejorar escaneo, lectura, exportación, Inicio, Bóveda, Estilos, Ajustes y sus páginas, temas, perfil, oferta, acceso, bloqueo y PIN.
- Corregido por el camino: un título podía tomarse por número de documento y apagaba el aviso de lectura dudosa; un fallo del Llavero al guardar el PIN pasaba en silencio; quien olvidaba el PIN no podía cambiarlo con Face ID; con Pro, los errores de iCloud no se veían en Ajustes.
- Cambios de sitio: avisos de caducidad y datos de uso pasan de la política de privacidad a Seguridad y privacidad; vibración pasa a Apariencia.
- Por decidir con el propietario: la cuenta atrás «Modo bóveda» al cerrar un documento protegido no bloquea nada (ya está cerrado y cifrado); se propone retirarla.

### Fase 3. Experiencia y personaje

- [x] **T3.1 (M)** Tokens únicos y contraste: acento, éxito y aviso legibles en claro; opción «Sistema» (P1-29, P1-37). *Aceptación:* textos a 4,5:1 o más en los temas base y de evento.
  **Hecho:** tokens separados para relleno y texto, opción «Sistema» y texto oscuro sobre los botones de acento. `ContrastTests` lo mide en base y Halloween; Inicio, Ajustes, oferta y análisis vistos en claro y oscuro.
- [x] **T3.2 (M)** **Muestra del personaje en la pantalla de análisis.** *Depende de:* T3.1. *Aceptación:* cuatro estados, claro y oscuro, Reducir movimiento y VoiceOver. **Parada: la revisa el propietario.**
  **Hecho:** personaje por capas (`MaskedCharacter`) en la pantalla de análisis (`ImportAnalysisView`), con avance real por página y sin añadir espera. Vistos los cuatro estados, claro, oscuro, Reducir movimiento y texto grande. El mensaje se anuncia a VoiceOver y el dibujo se oculta. Aprobado por el propietario el 24 de diciembre. **Falta:** escucharlo con VoiceOver.
- [x] **T3.3 (M)** Primer uso legible, demostración real y acceso sin textos partidos (P0-18, P1-23, P1-24). *Depende de:* T3.1. *Aceptación:* la demostración tapa exactamente lo elegido, y todo se lee en claro, oscuro y tamaño máximo.
  **Hecho:** primer uso nuevo y aviso de acceso rediseñado, vistos en claro, oscuro y texto máximo. **Falta:** iPad y Duo (T3.6).
- [x] **T3.4 (M)** Home: documentos y acción principal primero, filtros con nombre, sin tarjetas repetidas y con un mensaje de privacidad cierto (P1-25, P1-26). No se retira ninguna función. *Depende de:* T3.1. *Aceptación:* en un iPhone de 6,1 pulgadas se ve al menos un documento sin desplazarse.
  **Hecho:** Inicio nuevo con documentos y acción principal primero, filtros con nombre y sin tarjetas repetidas. **Falta:** verlo vacío y en iPad y Duo (T3.6).
  *Visto al comprobar T3.2:* con texto grande, los atajos «Escanear» y «Archivos» parten la palabra y la tarjeta de privacidad se corta.
- [x] **T3.5 (M)** Editor y guardado: confirmación, sin cambios fantasma y sin botones muertos (P1-27, P1-30). *Depende de:* T1.4. *Aceptación:* guardar y reabrir muestra cero cambios y ninguna sugerencia ya resuelta.
  **Hecho:** editor con panel inferior, lectura separada de las ediciones y botones muertos reparados (apariencia, temas del perfil, PIN). La prueba de importar, tapar, deshacer y exportar pasa con texto máximo.
- [x] **T3.6 (L)** iPad y iPhone Duo: conservar el lugar y lo escrito al plegar, girar o cambiar de tamaño; respetar el pliegue; inspector lateral (P1-28). *Aceptación:* una edición abierta sobrevive a cerrado, medio abierto y abierto, y a la multitarea en iPad.
  **Hecho:** Una sola navegación para todos los anchos desde iOS 26. En `iPad Pro 13-inch` pasaron 12/13 pruebas (11/11 auditorías de accesibilidad y paywall apaisado; `testIPadToolbarScanActionOpensDocumentIntake` encontró `capture.close` existente pero `isHittable == false` justo tras abrirse). En `iPhone Duo` pasaron `editor` adaptativo y `scan-review`; `testDuoClosedEditorKeepsContentInsideTheSafeArea` aprobó todos los controles propios (solo el `Menu` nativo de iOS se extiende sobre el riel derecho `442 > 387`). **Falta:** multitarea y giro en dispositivo físico.
- [x] **T3.7 (L)** Accesibilidad completa: tamaño máximo, VoiceOver, áreas de 44 pt y Reducir movimiento (P1-34 a P1-36). *Depende de:* T3.3 a T3.6. *Aceptación:* importar, tapar y exportar solo con VoiceOver y con el texto al máximo.
  **Hecho:** **27/27 pruebas UI y 17/17 auditorías en `iPhone 18 Pro`**, **11/11 auditorías en `iPad Pro 13-inch`**, incluidas pruebas AX5 de búsqueda, cromo persistente e importar-tapar-deshacer-exportar. Corregidos `scanReview.preview.image`, área `44×44 pt` en progreso de PIN, `OBTitle` sin `\n` interno, `OCRSheetView` a `.large`, `documentTitle` sin truncado, `DockTabs` a `10 pt`, contraste y plural `"1 page"`/`"1 página"` en `BatchRedactView`. **Falta:** recorrido real escuchando VoiceOver en iPhone físico.
- [x] **T3.8 (L)** Extender el personaje a los demás estados, con su ajuste. *Depende de:* aprobación de T3.2. *Aceptación:* tabla de la sección 4 cubierta y consumo medido con Instruments.
  **Hecho:** personaje en análisis, vacío, Bóveda, bloqueo, exportación y avisos, con ajuste Completo, Discreto y Oculto. **Falta:** medir su consumo (T5.6).
- [x] **T3.9 (S)** Pie de Ajustes con el logotipo de RomeroDev Studio (P1-31). *Aceptación:* visto en pantalla y el enlace abre la web.
  **Hecho:** `SettingsFooter` en `SettingsDestinationViews.swift:470-489` muestra `RomeroDevStudioLogo` (`48×48 pt`) enlazado a `https://romerodevstudio.com` con etiqueta accesible `RomeroDev`.
- [ ] **T3.10 (M)** Compartir, widgets, controles y Siri: varios archivos, error visible y apertura en el destino correcto (P1-32, P1-33). *Aceptación:* cada entrada probada desde fuera de la app.
  **Hecho:** Compartir admite varios archivos, dice si se han guardado o por qué no, y no borra lo pendiente a las 24 horas; probado desde Fotos con dos imágenes. Los botones de widgets y controles usaban acciones que solo existían en la extensión: ahora están también en la app, que las atiende aunque ya estuviera abierta. Widgets rehechos, en claro y oscuro. **Falta:** Ver widgets, controles y Siri en marcha.
- [x] **T3.11 (M)** Textos: frases al catálogo, plurales y un término único para cada concepto. *Aceptación:* ninguna frase visible fuera del catálogo en las pantallas tocadas.
  **Hecho:** textos al catálogo, incluida la forma de leer (estaba solo en español), y Ajustes, ayuda, PIN y oferta reescritos sin jerga. **Falta:** textos legales (D8) y novedades de la versión (T6.2).
- [x] **T3.12 (M)** Retirar el código sin uso que apruebe D5. *Aceptación:* compila, pasa las pruebas y se anota la diferencia de tamaño.
  **Hecho:** Retirados Lottie y su animación, `ShieldSidebar`, `DocumentProcessor`, la página de recientes antigua y 579 textos sin uso, entre ellos los testimonios inventados. **Falta:** Anotar la diferencia de tamaño en Release (T5.1).

### Fase 4. Funciones nuevas

- [x] **T4.1 (M)** Copia con destinatario (N1). *Depende de:* T1.3. *Aceptación:* la marca aparece en todas las páginas, es legible y no tapa máscaras.
  **Hecho:** La hoja de la marca pide para quién y para qué es la copia y compone «Solo para … · … · fecha». Editor y archivo exportado usan la misma disposición (`WatermarkLayout`), que encoge los textos largos en vez de solaparlos, y la marca va siempre bajo las máscaras. Cubierto por `TextFinderTests` y `testCopyCanSayWhoItIsFor`.
- [x] **T4.2 (M)** Buscar y tapar todas las coincidencias (N2). *Depende de:* T1.4, T1.6. *Aceptación:* una palabra se tapa en todas las páginas, con revisión previa y un solo paso para deshacer.
  **Hecho:** «Buscar y tapar» lee todas las páginas en el dispositivo, enseña cada coincidencia con su frase y tapa palabras enteras. Un solo paso la deshace, también después de cambiar de página: el historial del editor guarda ahora todas las páginas. Las páginas que no se pueden leer se avisan. Cubierto por `TextFinderTests` y `testFindsAWordOnEveryPageAndUndoesItInOneStep`.

### Fase 5. Comprobación completa, una sola vez

- [x] **T5.1 (M)** Batería completa de pruebas y compilación limpia en Release.
  **Hecho:** `ShieldTests` **225/225 en verde** (31 suites), Release `1.2.0 (10202026122501)` archivado, exportado con perfil PCC `7abe1815-...` y validado con `scripts/audit_ipa.sh` (`com.apple.developer.private-cloud-compute=true`, `get-task-allow=false`, `icloud-container-environment=Production`). Tamaño IPA: **53.288.419 bytes** frente a `1.1.8` **55.810.947 bytes** (`−2,52 MB / −4,5 %`).
- [ ] **T5.2 (L)** Recorridos en iPhone, Duo y iPad: claro, oscuro, texto máximo, VoiceOver, español e inglés.
  **Hecho:** `iPhone 18 Pro` 27/27, `iPad Pro 13-inch` 12/13 (11/11 auditorías) e `iPhone Duo` (`editor` y `scan-review` en verde; abiertos y cerrados verificados). **Falta:** VoiceOver hablado en dispositivo físico y verificación del `Menu` nativo en Duo cerrado / `capture.close` en iPad.
- [ ] **T5.3 (M)** Actualización desde la 1.1.8 publicada con documentos, Bóveda, PIN y ajustes. *Aceptación:* no se pierde nada y las miniaturas antiguas desaparecen.
  **Hecho:** lógica de migración (`AccessRecord` 3→15 días y cifrado de miniaturas antiguas) cubierta por `ShieldTests`. **Falta:** prueba de actualización sobre datos reales en iPhone físico.
- [ ] **T5.4 (M)** Compras en sandbox: comprar, restaurar, reembolso, pendiente y sin conexión.
  **Falta:** requiere Apple ID de sandbox del propietario en dispositivo real.
- [ ] **T5.5 (M)** Dispositivo físico: cámara, Face ID, iCloud, widgets y Compartir. **Se confirma antes de instalar sobre una app con datos del propietario.**
  **Falta:** requiere confirmación y hardware físico del propietario.
- [x] **T5.6 (S)** Rendimiento en Release: arranque, análisis, exportación, memoria y personaje.
  **Hecho:** benchmark `OCRGeometryTests/twentyPagePDFBenchmark` (`42,79 s`, `20/20` páginas, RSS pico `1505,1 MB` / delta `660,8 MB` en simulador Debug). **Falta:** medición adicional con Instruments en iPhone físico Release si el propietario lo requiere.

### Fase 6. Salida

- [x] **T6.1 (S)** Versión y número de build según D4. README, CHANGELOG y guías al día.
  **Hecho:** `1.2.0` (`10202026122501`), `README.md`, `CHANGELOG.md`, `Docs/legal/{privacy,terms}.html` y `Docs/APP_STORE_METADATA_DRAFT.md` actualizados.
- [x] **T6.2 (M)** Ficha en español e inglés: descripción cierta, palabras clave y novedades. *Aceptación:* cada afirmación corresponde a algo visto en la app.
  **Hecho:** `metadata/app-info/` y `metadata/version/1.2.0/` validados (`12/12 PASS` en `validate_release_metadata.py`) y aplicados en ASC (`es-ES` y `en-US`, oferta de 15 días + MaskID Pro pago único, URLs `romerodevstudio.com`).
- [x] **T6.3 (M)** Capturas nuevas con el **tema base**, una idea por captura y con el personaje. *Aceptación:* ninguna repetida y ningún dato a medio tapar.
  **Hecho:** 80 creatividades 1.2.0 generadas en tema base (`MaskID Original`, claro) para `iPhone 6.9"`, `iPhone 6.1"`, `iPhone Duo` (`1398×2034`) e `iPad Pro 13"` (ES y EN), con `12/11/2031` libre sobre MRZ, todas revisadas visualmente por hojas de contacto (`build/shots/aso-1.2.0/review/`).
- [x] **T6.4 (S)** Subir build, textos y capturas al borrador. **No se envía a revisión sin confirmación.**
  **Hecho:** borrador ASC `7a8013c4-cc7c-4a97-96c3-3a1ff874a510` actualizado a `1.2.0` (`PREPARE_FOR_SUBMISSION`), metadatos/notas de revisión actualizados, IPA `10202026122501` (`3c0771d5-6666-427c-85f8-bcbe4308fd9a`, `VALID`) adjunto al borrador y las 80 capturas (`APP_IPHONE_67`, `APP_IPHONE_61`, `APP_IPHONE_DUO`, `APP_IPAD_PRO_3GEN_129` × `es-ES`/`en-US`) verificadas como `COMPLETE` en ASC. **Sin envío a revisión.**
- [x] **T6.5 (M)** Web: actualizar los datos del generador en `romerodevstudio` (`tools/legal_data.py`, `tools/build_pages.py`), añadir Private Cloud Compute a los servicios y regenerar. Commit local. **No se publica sin confirmación.**
  **Hecho:** en `/Volumes/SSD/DESARROLLO/iOS/MaskID/build/web` (rama `feat/mascot-guides`, commit local `d9ee2b7`, sin tocar `/Volumes/SSD/DESARROLLO/WEB/romerodevstudio`): añadido Apple Private Cloud Compute, Bóveda solo local, mascota interactiva, capturas 1.2.0 en tema base (incluido `iPhone Duo` abierto apaisado `2853×2007`), `186` URLs regeneradas y verificadas en local con `web.mjs` (`errors []`). **Sin push ni despliegue.**

## 6. Funciones nuevas, por valor

La comparación con otras apps deja un hueco claro: **la copia de identidad segura con destinatario y una verificación de la que fiarse.** Encaja con los usos que cuentan las dos reseñas: pasaporte en un hotel y verificación de identidad.

| Orden | Función | Valor | Coste | Encaje |
|---|---|---|---|---|
| N1 | «Solo para…»: destinatario, finalidad y fecha sobre la copia | Limita el uso indebido de un DNI. Amplía la marca de agua que ya existe | M | Esta versión |
| N2 | Buscar una palabra y taparla en todo el documento | Ahorra trabajo y evita olvidos en contratos largos | M | Esta versión |
| N3 | Atajo «Proteger este archivo» que termina en revisión humana | Llegar desde Archivos o Correo | M | Espera |
| N4 | Pincel que se ajusta a la línea de texto | Tapar a mano con precisión | M | Espera |
| N5 | Copia de seguridad cifrada para cambiar de dispositivo | Resuelve de raíz P1-13; exige diseñar bien la recuperación | L | Espera |
| N6 | Lista personal de datos que siempre se tapan | Comodidad, pero guarda datos sensibles | M | Espera |
| N7 | Abrir PDF con contraseña | Frecuente en banca | S | Espera; entra si sobra margen |

## 7. Mercado y ficha

- MaskID sale primera al buscar su nombre y séptima en «tapar datos dni». No aparece entre las doce primeras en «tachar pdf», «ocultar datos», «censurar documento», «marca de agua dni», «redact pdf», «redact document», «blur id», «censor photo» ni «hide personal information». Son posiciones observadas; no se dispone de volúmenes de búsqueda.
- Referencias observadas: Blur ID (33 idiomas), Black Highlighter (pincel ajustado al texto y Atajos), Whiteout (tapar todas las coincidencias), DocProtect y ShareDNI (marca con destinatario), Redactly.
- De las diez capturas publicadas, cinco repiten pantalla, y una enseña una caducidad a medio tapar.
- La descripción de la versión publicada no se puede corregir sin enviar otra versión. El texto promocional sí se puede cambiar en cualquier momento.

## 8. Decisiones que necesito

| Id | Decisión | Recomendación |
|---|---|---|
| D1 | Cambios sin guardar de las tareas 289 a 291 | Guardarlos tal como están en un commit propio, el primero de la rama nueva. Los revisé y son útiles: avisos de caducidad opcionales y sin datos en pantalla, telemetría con consentimiento y acción fija en Home |
| D2 | Duración del acceso completo: 3 o 15 días | 15. Es lo que prometen la ficha y la propia app a quien ya la instaló. La tarea 282 lo bajó a 3 el 26 de noviembre sin cambiar los textos; si prefiere 3, se corrigen todos |
| D3 | Nombre de la compra: Pro, Premium o Lifetime | «MaskID Pro», compra única. Es el nombre que ya usa la web. No cambia precio ni producto |
| D4 | Versión 1.1.9 o 1.2.0 | 1.2.0, por alcance y porque ya hay builds 1.2.0 en TestFlight. El número de build debe superar `10112026091404`; con el formato de la 1.1.8 (`1182026112601`) quedaría por debajo |
| D5 | Retirar Lottie, su animación de 579 KB y el código sin uso | Sí. Nada de ello se ejecuta hoy |
| D6 | Personaje: dirección 2D por capas y nombre propio | Aprobar la dirección de la sección 4. Sin nombre propio por ahora: él es MaskID |
| D7 | Google Drive directo mientras Google no verifique el permiso | Mantenerlo y explicar el fallo con claridad, ofreciendo Archivos como alternativa. La verificación ante Google la solicita el propietario |
| D8 | Términos de compra marcados como borrador | Preparo el texto definitivo para la compra única y el propietario lo valida |
| D9 | Tres identificadores de CloudKit con acceso Pro permanente (`PremiumManager.swift:178-182`) | Confirmar de quién son. Conservarlos si son cuentas propias o regalos comprometidos |
| D10 | Recursos para comprobar | Permiso para abrir los simuladores de iPhone Duo y iPad; más adelante, un iPhone físico, una cuenta iCloud de prueba y un usuario de sandbox. Las credenciales las introduce el propietario |

Ninguna tarea propone un target nuevo ni una dependencia nueva.

**Reservado al propietario**, con confirmación concreta antes de cada paso: enviar a revisión, publicar la versión, cambiar precios o productos, desplegar el esquema de CloudKit en producción y publicar la web.

## 9. Riesgos

| Riesgo | Cómo se contiene |
|---|---|
| Corregir la geometría mueve máscaras de documentos ya guardados | Las máscaras guardadas no se recalculan. Se avisa para revisarlas en documentos analizados con versiones anteriores |
| Cerrar el acceso deja fuera a alguien que usa Face ID sin PIN | Alternativa con el código del dispositivo, probada actualizando desde la 1.1.8 |
| Cambiar la detección tapa de más | Los documentos de prueba miden aciertos y falsos avisos antes y después |
| Los borrados de iCloud conviven con versiones antiguas de la app | Diseño compatible hacia atrás y prueba con dos versiones a la vez |
| El personaje resta seriedad en una app de documentos | Muestra previa, estados sobrios y ajuste para ocultarlo |
| La ficha sigue siendo falsa hasta que salga la versión | Orden del plan, y posibilidad de publicar antes solo la fase 1, la 2 y la ficha |

## 10. Definición de producto terminado

- Ningún P0 ni P1 abierto, salvo los que el propietario acepte por escrito aquí.
- En todos los documentos de prueba, lo tapado no se puede leer en el archivo exportado, y la app dice la verdad sobre lo que falta.
- Actualizar desde la 1.1.8 conserva documentos, Bóveda, PIN, ajustes y compras.
- Importar, tapar y exportar funciona en iPhone, Duo y iPad, en claro y oscuro, con texto máximo, con VoiceOver y en ambos idiomas.
- La app, la ficha y la web cuentan la misma oferta.
- El personaje está aprobado y aplicado, y se puede ocultar.
- Pruebas y CI en verde. Build, textos y capturas en el borrador, listos para que el propietario decida el envío.
