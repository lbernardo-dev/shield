# Auditoría de retención y recorridos de MaskID

Fecha: 27 de noviembre de 2026  
Alcance: arranque, navegación, biblioteca, estilos, Bóveda, importación, captura, revisión, editor, OCR, exportación, onboarding, ajustes, paywall, permisos, analítica, avisos y estados vacíos/de error.

## Hallazgos y cambios

- **Inicio y camino por defecto:** una sesión lista abre la biblioteca/Home (`activeTab = .library`). Tras el bloqueo de sesión o el onboarding, no se necesita elegir una sección antes de proteger un documento.
- **Acción principal y zona de alcance:** en iPhone, «Proteger documento» permanece fija sobre la barra inferior y abre directamente el escáner con un toque. Si el escáner no está disponible, la ingesta cae al selector de fotos. Los accesos de Fotos y Archivos abren sus selectores nativos directamente. En iPad se mantiene la acción principal en el panel Home y el acceso de escaneo en la barra superior abre también el escáner directamente.
- **Valores por defecto:** la biblioteca muestra todos los documentos; filtros y búsqueda solo se aplican cuando el usuario los elige. La acción principal usa escaneo como ruta predeterminada y no altera el original ni confirma una exportación sin revisión.
- **Estados vacíos y continuidad:** Home sigue ofreciendo la acción principal cuando la biblioteca está vacía. Una búsqueda o categoría sin resultados conserva una salida explícita para limpiar la consulta y los filtros. Las alertas de caducidad de la Bóveda no bloquean la lista ni la edición.
- **Avisos y privacidad:** antes de este cambio, desbloquear la Bóveda podía disparar la solicitud del permiso de notificaciones y los avisos mostraban el título del documento. Los avisos pasan a estar apagados por defecto y requieren activar el control de Ajustes > Privacidad. El texto de la notificación es genérico y la desactivación cancela avisos pendientes y entregados. El sistema solo programa avisos locales de caducidad para documentos de la Bóveda que tengan fecha; no perfila estados emocionales, ubicaciones ni horarios de uso.
- **Feedback tras volver:** la app puede proponer feedback privado en una pausa natural después de que alguien vuelva tras 30 días y complete un resultado. No envía una notificación push. Cambié la copia de «Te damos la bienvenida» por una pregunta sobre el flujo de protección, aclara que opinar es opcional y que se puede cerrar en cualquier momento.
- **Analítica y progreso:** la analítica de producto es opcional y requiere consentimiento explícito. Añadí eventos consentidos de origen de ingesta, preset elegido, búsqueda enviada y cambio de hápticos; no incluyen texto de consulta ni metadatos del documento y no se registran con Analytics desactivada. La biblioteca muestra recuentos de documentos protegidos, documentos redactados y contenido de la Bóveda; los documentos se persisten cifrados. El indicador de Home describe el procesamiento local por defecto, la Bóveda cifrada y la analítica opcional.

## Recorrido principal medido

1. Abrir la app: puede mostrarse el splash no interactivo; el acceso autenticado abre Home.
2. Tocar «Proteger documento» una vez: abre el escáner. En dispositivos sin escáner compatible, se abre Fotos.
3. Capturar o elegir el documento y confirmar la revisión del contenido importado.
4. Revisar/aplicar redacciones y exportar de forma verificada.

El primer acceso a cámara, selector de archivos, autenticación o exportación conserva sus confirmaciones nativas y de seguridad. No se encadenan acciones destructivas ni se omite la revisión del documento.

## Inventario de rutas y salidas

| Superficie | Estado revisado | Salida o acción siguiente |
| --- | --- | --- |
| Arranque y sesión | Splash, onboarding, bloqueo y shell listo | Onboarding permite volver/omitir; el bloqueo ofrece autenticación y recuperación; sesión lista abre Biblioteca. |
| Biblioteca y búsqueda | Sin documentos, filtros vacíos, lista y búsqueda OCR | La acción fija inicia captura; borrar filtros devuelve resultados; «Ver todos» abre lista completa. |
| Estilos | Colecciones finitas con documento/país predeterminados | Elegir estilo abre el selector de origen; no hay feed ni final de lista que bloquee la navegación. |
| Bóveda | Bloqueo, lista vacía, documentos caducados y selector sin documentos elegibles | Autenticación abre la Bóveda; estado vacío permite añadir; el selector conserva Cancelar; avisos no bloquean la lista. |
| Captura e importación | Selector, permisos, progreso, cancelación y error recuperable | El usuario puede cerrar/cancelar; errores conservan reintento cuando hay una fuente reutilizable. |
| Revisión de captura | Alineación, páginas y confirmación | Permite cancelar o continuar al editor; la revisión no salta automáticamente. |
| Editor y OCR | Sin detecciones, páginas pendientes, errores de persistencia y búsqueda | OCR vacío explica el estado y da acción de reintento/manual; errores son descartables; cierre con cambios pide decisión. |
| Exportación | Riesgo pendiente, revisión batch, error de generación y éxito | El bloqueo explica qué falta; los errores ofrecen reintento; un exporte verificado termina el flujo sin autoabrir otra tarea. |
| Ajustes y privacidad | Analytics, avisos, estado de suscripción, nube y políticas | Cada control es opt-in; fallos de producto permiten reintentar; hojas y vistas tienen cierre/regreso. |
| Paywall/acceso | Productos cargando, vacíos, error de compra o acceso limitado | Carga fallida ofrece reintento cuando no es una barrera de acceso; restaurar compras y soporte permanecen disponibles. |

El selector «Añadir a Bóveda» puede mostrar que todos los documentos ya están protegidos; el control Cancelar sigue disponible. Las colecciones de estilos son contenido finito por diseño, y completar una exportación es un punto de parada intencional.

## Evaluación de los seis pilares

| Pilar | Evaluación para MaskID |
| --- | --- |
| Disparador | El caso de uso nace de una necesidad documental concreta. No se crea segmentación emocional ni recordatorios basados en actividad, desplazamiento o ansiedad. Los avisos de caducidad son opcionales y funcionales. |
| Acción mínima | Escaneo desde la acción inferior en un toque; Fotos y Archivos conservan accesos directos. La revisión de redacciones y la confirmación de exportación siguen siendo necesarias para evitar errores con datos sensibles. |
| Camino por defecto | Home es la sección inicial; la biblioteca y el escáner tienen valores por defecto previsibles. La ruta principal no añade una pantalla de selección antes de iniciar la captura. |
| Recompensa | Se mantiene feedback de éxito determinista y configurable por las preferencias del sistema. No se añaden premios aleatorios, variación impredecible ni patrones tipo tragaperras. |
| Continuidad | Se corrigen salidas de búsqueda vacía y biblioteca vacía. No se fuerza la siguiente tarea ni se elimina una señal de parada: proteger, exportar y cerrar son acciones completas por sí mismas. |
| Inversión | El usuario conserva su biblioteca cifrada y preferencias en el dispositivo. Los pocos eventos de interacción son voluntarios, coarse-grained y están consentidos; se usan para mejorar flujos generales, no para decidir premios, precios o recordatorios por persona. |

## Cobertura y límites

Se revisaron rutas raíz y condiciones de estado en el código de las superficies de la tabla, además de las auditorías de editor, exportación, accesibilidad y Home de `tasks/details/278-*`, `279-*` y `281-*`. Esta pasada no sustituye una regresión visual manual en cada tamaño/orientación ni una prueba de permisos reales en dispositivo. No se cambió el orden de edición, revisión o exportación.
