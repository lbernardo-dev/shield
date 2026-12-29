# MaskID: auditoría y plan de evolución integral

Fecha: 29 de diciembre de 2026. Árbol auditado: `main` en `d6a57ae`, el código de la 1.2.0 publicada.

Es el plan vivo. Sustituye a `2026-12-24-auditoria-integral-y-plan.md`, que queda como registro de la 1.2.0; sus tareas abiertas se heredan aquí.

**Estado: decisiones D1 a D8 respondidas el 29-12-2026. En curso en `feat/1.3.0-evolucion`. El editor es la pantalla de muestra del rediseño y espera la validación del propietario.**

## 1. Resumen ejecutivo

La 1.2.0 arregló la base: geometría, exportación, Bóveda y diseño. Está publicada desde el 26 de diciembre. Quedan tres problemas, por este orden:

1. **La prueba gratuita puede no existir.** Quien descargó MaskID hace más de 3 días y actualiza, o abre la app tarde, pasa directo a la compra obligatoria.
2. **Los perfiles por finalidad prometen más de lo que tapan.** Cuatro dicen «Oculta firma» y ninguno la tapa. Ninguno tapa la foto.
3. **Casi nadie llega a la ficha.** Se observan unas 205 impresiones y 24 visitas en cinco semanas. Sin tráfico no se puede medir ni optimizar la conversión.

Dirección propuesta: una **1.2.1 correctiva inmediata** y una **1.3.0** centrada en una idea que la competencia revisada no ofrece: **saber a quién has dado cada copia y preparar la siguiente en segundos.**

## 2. Veredicto

Buen producto, con identidad y una base técnica sólida. No está terminado: falla la entrada (prueba), falla una promesa central (perfiles) y no tiene un motivo para volver.

## 3. Evaluación por área

| Área | Nota | Razón |
|---|---|---|
| Protección | 7/10 | Exportación aplanada y honesta. Los perfiles no cumplen lo que dicen |
| Datos y seguridad | 7/10 | Cifrado y una sola puerta a la Bóveda. Falta probar en dispositivo físico |
| Acceso y compra | 3/10 | Oferta clara, pero la lógica retira la prueba |
| Activación | 5/10 | Cuatro pasos y un aviso antes del primer documento. Se pide un PIN sin tener nada que proteger |
| Retención | 3/10 | Solo caducidades. Nada responde a «¿a quién le di mi DNI?» |
| Diseño | 7/10 | Coherente. Biblioteca sin miniaturas y acciones duplicadas en Duo |
| Ficha y ASO | 4/10 | Texto cierto. Capturas que no venden y posiciones bajas |
| Web | 7/10 | Página de producto muy buena. Sin contenido que atraiga búsquedas |
| Medición | 3/10 | Analítica desactivada por defecto, correcto; tampoco se siguen los datos de Apple |
| CI | 2/10 | Los cinco últimos envíos consultados a `main`, en rojo |

Son juicios razonados, no mediciones.

## 4. Qué se comprobó y qué no

**Comprobado:** código de acceso, compra, primer uso, perfiles, exportación, novedades, Ajustes, Siri y widgets; estado en App Store Connect; informes de Apple; búsquedas en la tienda de España y EE. UU.; siete competidores; catálogo del estudio; web publicada; registros de la CI; textos (1.434 claves, sin traducciones ausentes); compilación para pruebas en simulador. La lógica real de la prueba se ejecutó con cuatro situaciones.

**No comprobado:**
- Pruebas unitarias: ver «Registro» al final.
- Recorrido en pantalla: solo se han visto las capturas publicadas de la 1.2.0.
- RevenueCat: sin conexión en esta sesión, así que no hay datos de compras.
- Dispositivo físico, compras en sandbox, iCloud entre dos dispositivos, VoiceOver hablado, actualización real desde la 1.1.8.

## 5. Hallazgos

Certeza: **E** reproducido ejecutando la lógica · **C** confirmado en código · **O** observado en datos o pantallas · **D** deducción · **V** por verificar.

### P0

| Id | Hallazgo | Dónde | Certeza |
|---|---|---|---|
| P0-1 | La prueba se cuenta desde la descarga original, no desde que se empieza. A) Con prueba en curso, al actualizar se recorta a 3 días desde la descarga. B) Descarga de hace 10 días que empieza hoy: caduca en la siguiente comprobación. C) Primera apertura a los 4 días: compra obligatoria sin haber usado la app | `PremiumManager.swift:640-684` | E (lógica), V en dispositivo |
| P0-2 | El filtro «solo desde 1.2.0» no filtra. En iOS `originalAppVersion` es el número de build ([Apple](https://developer.apple.com/documentation/storekit/apptransaction/originalappversion)), y `1182026112601` se compara como mayor que `1.2.0` | `PremiumManager.swift:672` | E |
| P0-3 | Alquiler, Hotel, Empleo y Banca dicen que ocultan la firma. No existe como dato en los perfiles y la app no la tapa. Empleo promete también «familia» | `RedactionPresets.swift:120-141`, `EditorViewModel.swift:596-627` | C |

En sandbox Apple devuelve siempre el 1 de agosto de 2013, así que la prueba tampoco sobrevive a un segundo arranque al ensayar compras (E). No hay test de esta ruta completa: el existente solo comprueba la fusión de fechas.

### P1

| Id | Hallazgo | Certeza |
|---|---|---|
| P1-1 | Un perfil solo se aplica a la página abierta. El reverso del DNI queda sin tratar, aunque la exportación avisa de páginas sin revisar | C |
| P1-2 | Ningún perfil tapa la foto. La AEPD la cita entre los datos excesivos en hospedajes, junto con la caducidad y los padres | C |
| P1-3 | Cada exportación gasta prueba. Corregir una errata y volver a exportar el mismo documento la agota | C |
| P1-4 | Cuentan como «protegidas» también las exportaciones sin ninguna máscara | C |
| P1-5 | El primer uso pide un PIN antes de tener documentos y después muestra otra pantalla para activar la prueba | C |
| P1-6 | Las capturas publicadas muestran «1 de 5 tapados» con cuatro zonas negras, recuadros que cortan «LÓPEZ» y nombre completo visible. Falta saber si es el documento de muestra o un fallo con fotos reales | O, causa V |
| P1-7 | Biblioteca con iconos genéricos en vez de la miniatura protegida; puede ser solo el modo de capturas | O, causa V |
| P1-8 | La CI compila con un Xcode anterior que no conoce `toolbarVerticalEdge`. Nada vigila `main` | O |
| P1-9 | Pantallas del estudio incompletas: falta «El estudio»; el aviso de versión ocupa la hoja entera, no tiene X y consulta cada 6 horas, no una vez al día; Novedades no tiene cabecera animada ni test que exija notas | C |
| P1-10 | README, CHANGELOG y plan anterior dicen que la 1.2.0 no se ha enviado o está en revisión | C |
| P1-11 | Declaraciones de accesibilidad de la ficha en borrador | O |

### P2

- En Duo, «Tapar todo» y la lista de datos salen dos veces en la misma pantalla.
- La pestaña «Estilos» ocupa un lugar principal con poco uso previsible (D).
- Restos de cuota gratuita y suscripciones: `home_quota_warning_title`, `onboarding_archetype_*`, `quota_milestone`, filas mensual y anual. Conservar lo que necesiten antiguos suscriptores.
- PDF con contraseña: se rechaza sin permitir escribirla.
- Unos 100 tamaños de letra y 109 radios escritos a mano.

## 6. Mercado

**Embudo observado** (informes de Apple, 21 nov – 27 dic, sin duplicados): unas 205 impresiones, 24 visitas a la ficha y 11 toques. Descargas nuevas visibles: entre 2 y 4. Apple omite cifras pequeñas, así que las descargas reales pueden ser más. La muestra no permite sacar conclusiones de conversión.

**Posición en búsqueda** (29 dic, API pública, orientativa):

| Búsqueda | Posición |
|---|---|
| proteger dni (ES) | 4 de 13 |
| tachar pdf (ES) | 23 |
| censurar documento (ES) | 24 |
| ocultar datos (ES) | 25 |
| marca de agua dni (ES) | 27 |
| tapar datos dni, pixelar foto (ES) | No aparece |
| redact pdf, redact document, blur id, watermark id (US) | No aparece |

**Competidores**

| App | Valoraciones EE. UU. | Precio en EE. UU. | Qué hace bien |
|---|---|---|---|
| Whiteout | 254 (4,3) | Suscripciones de 1,99 a 29,99 $ | Marcado por línea y palabra. Se le critica no dejar probar lo de pago |
| DAMA | 190 (4,7) | 4,99 $ único | Un toque sobre capturas. Le piden pincel |
| Blur ID | 32 (4,8) | 7,99 $ de por vida o 4,99 $/año | Chats y 33 idiomas |
| ShareDNI | Pocas | 1,99 $ de por vida | Marca «solo para…» y envío de varios documentos |
| DocProtect | Pocas | No consultado | Cancelar un envío no gasta exportación |

MaskID cuesta 9,99 € en España: es el pago único más alto de los revisados. Se justifica con PDF de varias páginas, comprobación, Bóveda y iPad, pero la ficha no lo demuestra.

**Contexto favorable en España:** la AEPD dice que los hospedajes [no pueden pedir copia del DNI](https://www.aepd.es/prensa-y-comunicacion/notas-de-prensa/aepd-informa-de-que-no-esta-permitido-solicitar-copia-dni-o-pasaporte-en-hospedajes). [INCIBE](https://www.incibe.es/ciudadania/blog/precauciones-tener-en-cuenta-si-vas-enviar-tu-dni-por-internet), OCU y varios bancos publican consejos para enviarlo.

## 7. Posicionamiento

> **MaskID prepara la copia justa de tu documento para cada trámite, y recuerda a quién se la diste.**

- **Para quién:** quien envía su DNI, nómina o contrato para alquilar, trabajar, viajar o abrir una cuenta.
- **Diferencia:** finalidad, destinatario, comprobación y registro en un solo recorrido, en el dispositivo.
- **Por qué pagar:** cada trámite nuevo aprovecha lo que ya está guardado.
- **Por qué volver:** el registro de copias gana valor con el tiempo.

## 8. Funciones nuevas

| Función | Clase | Tamaño | Motivo |
|---|---|---|---|
| **Copias entregadas**: destinatario, finalidad, fecha y qué quedó visible | ALTO VALOR | M | Diferencia y retención. La marca ya guarda destinatario y finalidad |
| **Nueva copia para…** desde un documento guardado | ALTO VALOR | M | El segundo uso pasa a ser elegir destinatario, revisar y enviar |
| **Consejo por finalidad**, con fuente y fecha | ALTO VALOR | S | «Un hotel no puede exigirte copia». Informa, no da asesoría legal |
| Abrir PDF con contraseña | ALTO VALOR | S | Frecuente en banca |
| Perfiles completos: firma, foto, todas las páginas | IMPRESCINDIBLE | M | Cumplir lo que se promete |
| Atajo «Proteger este archivo» con revisión humana | FUTURA | M | Tras validar el registro |
| Pincel ajustado al texto | FUTURA | M | Lo ofrece Whiteout |
| Copia de seguridad cifrada para cambiar de móvil | FUTURA | L | Exige diseñar la recuperación |
| Más idiomas en la app | FUTURA | L | Primero demostrar tracción en español e inglés |
| Más IA, personaje 3D, cuentas, macOS, logros | NO RECOMENDADO | – | No resuelven los problemas detectados |

El registro guarda un resumen cifrado en el dispositivo, nunca otra copia de la imagen, y se puede borrar.

## 9. Monetización

- Mantener **compra única** y **9,99 €**. No hay datos para mover el precio.
- Cambiar la prueba (decisión D1): **3 documentos protegidos, sin límite de días**. Enviar un DNI es un uso esporádico; tres días de calendario castigan a quien descarga hoy y lo necesita la semana que viene.
- Contar documentos, no exportaciones. Repetir o corregir el mismo no gasta.
- Mostrar la oferta tras una copia terminada o al agotar la prueba, no antes.
- No añadir suscripción: no hay coste recurrente que la justifique.

## 10. Primer uso y retención

- Recorrido: bienvenida, finalidad, demostración y **primer documento real**. El PIN se ofrece al guardar el primero o al entrar en la Bóveda.
- Sin pantalla de activación: Inicio muestra cuántos documentos gratis quedan.
- **Primera victoria:** primera copia exportada con todas las páginas revisadas.
- Retención: copias entregadas, nueva copia en segundos y aviso de caducidad ya existente. Sin rachas ni notificaciones comerciales.

## 11. Feedback y reseñas

El sistema ya existe y usa la API oficial tras un resultado útil. Se conserva. Se añade una pregunta opcional al cerrar la compra sin comprar. Hay dos reseñas de cinco estrellas, sin quejas que atender; se preparan respuestas y se publican solo con permiso.

## 12. Ecosistema

Once apps publicadas. Conexiones con sentido:

| App | Relación | Propuesta |
|---|---|---|
| Renuvia | Vencimientos | La mejor: ofrecer el seguimiento completo de una caducidad. Requiere trabajo en Renuvia |
| SchoolSnap | Trámites escolares | Mención en una guía |
| UpLedger | Nóminas y recibos | Mención en una guía |
| Kinsera, VitalsPath, Culmina, SnapInbox, StreakReps, VitalsBud, BuzzWatch | Público distinto | Solo en «El estudio» |

Ahora: pantalla «El estudio». No se comparte ningún documento entre apps ni se crea una cuenta común.

## 13. Interfaz

- Biblioteca con miniatura protegida real, si P1-7 se confirma.
- Una sola acción «Tapar todo» en iPad y Duo; el panel izquierdo queda para el documento.
- Finalidad y destinatario en el mismo paso.
- Copias entregadas dentro de cada documento y como filtro de Inicio. Sin pestaña nueva.
- Movimiento solo donde explica algo: la máscara que se posa y la copia que pasa al registro.

## 14. Personaje

Se mantiene el personaje actual con las mismas formas y colores. Solo mejora el acabado: bordes, cinta del sombrero, luz y sombra del ala. Lo mismo para el icono (D8). Entra en Novedades, en el aviso de versión y en el registro vacío. Sigue pendiente medir su consumo.

## 15. ASO, web y marketing

- **Capturas:** rehacer las cinco primeras. Orden: antes y después de un DNI; «Solo para…»; finalidad; comprobación; copias entregadas. Datos coherentes, nada a medio tapar y tema base.
- **Subtítulo final:** «Tapar y ocultar datos del DNI» / «Redact & Watermark ID and PDF». El de la 1.2.0 no contenía «DNI» ni «PDF».
- **Palabras clave:** quitar las repetidas con el subtítulo y sumar «ocultar», «firma» y «alquiler». Son hipótesis; se medirá la posición antes y 30 días después.
- **Página personalizada** de la ficha para DNI y alquiler: hoy no hay ninguna.
- **Web:** tres guías en ambos idiomas: copia del DNI en un hotel, cómo enviar el DNI para alquilar, y por qué un rectángulo negro en un PDF no basta. Las guías actuales tratan de desarrollo y Salesforce y no atraen a este público.
- **Redes:** ya hay 30 días de material. Revisar precios y capturas antes de usarlo, y elegir uno o dos canales.

## 16. Medición

Métrica principal: **copias protegidas terminadas por persona activa y mes**. Solo se conoce con consentimiento, así que se acompaña de datos de Apple y RevenueCat: visitas, descargas, compras por descarga y reembolsos. Revisión mensual. Sin herramientas nuevas. Línea base: la tabla de la sección 6.

## 17. Riesgos

| Riesgo | Contención |
|---|---|
| Registros de prueba ya recortados siguen en Llavero e iCloud | Nueva versión del registro que los repara, con pruebas desde datos v1 a v5 |
| Reinstalar para repetir la prueba | El Llavero e iCloud ya lo limitan. Se acepta el resto |
| Tapar de más con firma y foto | Son sugerencias revisables; se mide con documentos de prueba |
| El registro de copias es sensible | Cifrado, local, borrable y tras la misma autenticación si procede de la Bóveda |
| Consejos legales que caducan | Fuente y fecha visibles, revisión en cada versión |

## 18. Decisiones del propietario

| Id | Decisión | Respuesta (29-12-2026) |
|---|---|---|
| D1 | Modelo de prueba | 3 documentos protegidos, sin límite de días |
| D2 | Prueba nueva, una vez, para todos los que no han comprado | Sí |
| D3 | Salida | Una sola versión completa, la 1.3.0. No habrá 1.2.1 |
| D4 | Copias entregadas como eje de la 1.3.0 | Sí |
| D5 | Subtítulo «Tapar y ocultar datos del DNI» / «Redact & Watermark ID and PDF» | Sí |
| D6 | Tres identificadores de iCloud con Pro permanente | Son del propietario. Se mantienen. Pide poder regalar Pro temporal o permanente: T19 |
| D7 | iPhone para las pruebas | El del propietario. Tiene datos personales: se confirma antes de cada instalación |
| D8 | Dirección de diseño: A Contraluz, B Ventanilla, C Antifaz | **B, Ventanilla.** En las pestañas del editor solo se ven los iconos; la elegida se abre con su nombre y las demás se contraen. El personaje y el icono no se rediseñan: solo se mejora su acabado. Se añade un set de iconos Pro |

## 19. Hoja de ruta

S, M y L son tamaños relativos de esfuerzo.

Todo sale en la 1.3.0 (D3).

### Base

- [x] **T1 (M, P0-1, P0-2)** Quitar la fecha de descarga como inicio, reparar registros y aplicar D1/D2. *Archivos:* `PremiumManager`, `SubscriptionExperience`, textos, términos. *Acepta:* todo registro anterior sin compra vuelve a empezar la prueba; quien compró no cambia; reinstalar con Llavero no la reinicia. *Depende de:* D1, D2.
- [x] **T2 (M, P0-3, P1-1, P1-2)** Perfiles que cumplen su texto: firma y foto sugeridas, en todas las páginas y en un paso de deshacer. *Archivos:* `RedactionPresets`, `EditorViewModel`. *Acepta:* una prueba por perfil compara texto y resultado en un DNI de dos caras y un contrato.
- [ ] **T3 (S, P1-8)** CI con el Xcode del proyecto, o en el Mac del propietario si GitHub no lo ofrece. *Acepta:* un envío en verde.
- [x] **T4 (S, P1-6)** Reproducir con una foto y corregir el contador y los recuadros donde esté la causa. *Acepta:* el número coincide con lo tapado.
- [x] **T5 (S, P1-10)** Documentación al día (`README.md`, `CHANGELOG.md` y registro de la 1.2.0 publicada). *Depende de:* T1.
- [ ] **T6 (S)** Notas, ficha, web y build. *Depende de:* T1 a T5. Envío y publicación, con permiso.

### Evolución

- [x] **T7 (S, P1-3, P1-4)** Contar documentos protegidos. *Depende de:* D1. Hecho dentro de T1.
- [x] **T8 (M, P1-5)** Primer uso hasta un documento real y PIN en contexto. *Acepta:* de abrir a elegir documento sin pasar por PIN ni activación.
- [x] **T9 (M)** Copias entregadas. *Depende de:* D4. *Acepta:* cada exportación crea una entrada; se busca, se borra y nunca guarda la imagen; las bases antiguas abren igual.
- [x] **T10 (M)** Nueva copia para… *Depende de:* T2, T9. *Acepta:* segunda copia sin importar de nuevo y con revisión obligatoria.
- [x] **T11 (S)** Consejo por finalidad con fuente.
- [x] **T12 (S)** PDF con contraseña. *Acepta:* la contraseña no se guarda.
- [x] **T13 (M, P1-9)** Las tres pantallas del estudio según `PENDIENTE-PANTALLAS-DEL-ESTUDIO.md`: Novedades, hoja de versión y «El estudio», con pie de Ajustes, ID de usuario plegado y correos unificados. Vistas en iPhone, iPad y Duo, claro y oscuro, texto máximo y dos idiomas. *Falta:* VoiceOver hablado en un iPhone real (T15).
- [x] **T14 (M, P1-7, P2)** Biblioteca con miniaturas, Duo sin duplicados y limpieza de restos. *Hecho:* eliminado «Tapar todo» duplicado en iPad/Duo (`EditorDock` cuando `onOpenList == nil`) y borradas 7 claves huérfanas (`home_quota_warning_*`, `onboarding_archetype_*`). P1-7 confirmado: Inicio y Bóveda usan `DocumentThumbnailView`. Borrados los cálculos de ahorro y 3 textos huérfanos del pago, y el evento `quota_milestone`.
- [ ] **T15 (L)** Comprobación completa: iPhone, iPad y Duo, claro y oscuro, texto máximo, dos idiomas; y lo heredado de la 1.2.0 (actualización con datos, sandbox, iCloud, Face ID, VoiceOver, widgets, consumo del personaje). *Depende de:* D7.
- [x] **T16 (M)** Capturas, subtítulo, palabras clave, página personalizada y accesibilidad de la ficha. *Depende de:* D5, T15. *Hecho:* 10 creatividades por idioma en iPhone 6,9", iPad 13" y iPhone Duo (60, `scripts/compose_store_creatives_1_3_0.py`), sin vídeos; subtítulo, palabras clave y textos en `metadata/`; propuesta de página personalizada en `LANZAMIENTO_1.3.0.md`. *Falta:* subirlas a App Store Connect y retirar los vídeos actuales, con permiso.
- [x] **T17 (M)** Página de producto, el resto de menciones y tres guías en la web. Publicar, con permiso. *Hecho:* rama `maskid-1.3.0` de la web, sin publicar.
- [ ] **T19 (S)** Regalar Pro. El propietario lo concede en RevenueCat con el código de soporte que la app copia en Ajustes. *Hecho en código:* copiar el código, mostrar la fecha de fin, conservar la prueba sin usar cuando el regalo acaba. *Falta:* conceder y retirar uno de verdad en un iPhone.
- [ ] **T20 (L)** Rediseño según D8: acabado del icono y del personaje, set de iconos Pro que se eligen en Ajustes, colores y tipografía, pantallas, escaneo con Metal, transiciones y hápticos. Primero una pantalla de muestra para validar. *Depende de:* D8.
  - [x] Muestra: editor y revisión del escaneo, con colores, letra de títulos, pestañas, bandeja, fondo de papel oficial y máscaras que se pegan como cinta. Claro, oscuro, Halloween, español, inglés y letra grande vistos en simulador. Sin probar en un iPhone real.
  - [x] Validación del propietario.
  - [x] Diseño extendido a Inicio, captura, lotes, exportación con sello, bóveda con cajas, estilos, bienvenida, pago, Ajustes, PIN, widgets y extensión de compartir.
  - [x] Novedades (versión 1.3.0), aviso de nueva versión con el icono activo (Pro) o el original (gratis), e ID de usuario plegado en Ajustes › Ayuda.
  - [x] Pantalla «El estudio», icono base retocado, 7 iconos Pro con selector, regla de icono gratis siempre y escaneo con Metal (`f7eddb9`).
  - [x] Márgenes de los 9 iconos revisados: correctos, sin cambios. Revisión en iPad y Duo hecha en simulador.
  - [ ] Revisión en un iPhone real.
- [x] **T18 (S)** Paquete de lanzamiento y revisión de métricas a los 30 días. *Hecho:* `Docs/release-cycle/04_RELEASE/LANZAMIENTO_1.3.0.md`. Las métricas se miran 30 días después de publicar.

## 20. Producto terminado

- Ningún P0 ni P1 abierto.
- Toda persona nueva o que actualice puede probar MaskID antes de pagar.
- Cada perfil tapa lo que dice, en todas las páginas.
- La segunda copia de un documento no exige importarlo otra vez.
- El usuario puede responder «¿a quién le di mi DNI?».
- App, ficha y web cuentan la misma oferta.
- CI en verde y T15 cerrada, con lo no verificado escrito aquí.

## Registro

- 29-12-2026: auditoría terminada. Compilación para pruebas correcta. Pruebas unitarias en cola: la máquina tenía una carga superior a 600 por otras sesiones. Última ejecución anotada: 233 de 233 el 25 de diciembre, antes de los últimos cambios de la 1.2.0.
- 29-12-2026: suite de la 1.2.0 ejecutada: 247 de 247.
- 29-12-2026: T1 y T7 en código. El registro v6 guarda qué documentos se protegieron y ya no usa fechas ni `AppTransaction`. La última copia gratis se puede compartir antes de que aparezca la compra. Las exportaciones sin nada tapado no cuentan. Al publicar hay que cambiar la oferta en la ficha, las notas de revisión y la web.
- 29-12-2026: `f7eddb9` (iconos Pro, regla gratis, «El estudio», Metal y fix de compilación en `SettingsView.swift`). `ShieldTests`: 234/234 y 3 UI tests en verde. Push hecho a `origin/feat/1.3.0-evolucion`.
- 29-12-2026: bloque de ajustes rápidos: T5 (`README.md`, `CHANGELOG.md`), T13 correos unificados a `support@romerodevstudio.com` (incluido `AppEngagementKit` y `Docs/legal/*.html`), T14 sin «Tapar todo» duplicado en iPad/Duo y 7 claves huérfanas borradas, más tests de correo y catálogo vacío.
- 29-12-2026: T2 en código. Cada perfil tapa todas las páginas y añade la marca en un solo paso de deshacer. Foto: Alquiler, Hotel y Compraventa. Firma: esos tres, Empleo y Banca. Hotel tapa también la caducidad, y todos los perfiles de serie el MRZ, que repite soporte y fechas. Si no aparece la foto o la firma prometida, la app lo avisa. `RedactionPresetTests` prueba cada perfil en un DNI de dos caras y en un contrato con datos sintéticos. Límites: la firma solo se encuentra junto a un rótulo «Firma» (no «Fdo.»), y los perfiles personalizados no ofrecen foto ni firma. Sin probar con fotos reales.
- 29-12-2026: T4, T8, T9, T10, T11, T12 y T14 en código. T4 se reprodujo con un DNI sintético, no con una foto real: el editor y la exportación usaban reglas distintas para decidir si un dato estaba tapado; ahora comparten `AutoRedactions.hides`. El registro de copias se cifra aparte (`delivered-copies.secure`), no se sincroniza y se vacía al borrar todos los documentos. La prueba empieza sola al terminar la presentación; quien actualiza sigue viendo el aviso. Política de privacidad y condiciones de compra actualizadas en `Docs/legal`; en la web, sin publicar.
- 29-12-2026: T13, T16, T17 y T18 cerradas; de T20 queda verla en un iPhone real. Batería completa repartida en cinco simuladores (iPhone, iPad, Duo): 244 unitarias y todas las de interfaz en verde, una omitida (`revenueCatOfferingPackages`, necesita la tienda). Encontrado y corregido: cierre en iPad al tocar un botón que se quita a sí mismo (`PressFeedback`), resumen de lotes cortado con texto máximo, plurales, y finalidades bajo la barra del Duo abierto. Tres pruebas estaban mal planteadas y se ajustaron: menú del Duo cerrado, aviso al copiar el ID y campo de búsqueda en iPad.
- 29-12-2026: `Docs/legal/privacy.html` contrastada con el código. Decía que el registro de prueba no guarda identificadores de documento y citaba `AppTransaction`; ahora describe el registro v6, el total de documentos, el identificador de iCloud, la consulta al catálogo del App Store, el correo de soporte y qué queda al desinstalar.
- 29-12-2026: build 10302026122901. CI: el envío anterior falló porque GitHub no asignó máquina, no por el código. Sin hacer, necesita al propietario: iPhone real, compra en sandbox, iCloud entre dispositivos, VoiceOver hablado, regalo de Pro (T19), subida y publicación.
- 29-12-2026: web publicada y borrador 1.3.0 creado en App Store Connect, sin enviar a revisión. Subtítulo y palabras clave ajustados con las posiciones de ese día en España: «proteger dni» 4, «ocultar datos dni» 5, «tachar dni» 9, «tachar pdf» 21, «marca de agua dni» 27, «censurar pdf» 47; «tapar dni» sin posición y con poca competencia. En Estados Unidos solo aparece «mask id» (1). Es la línea base para medir a los 30 días.
