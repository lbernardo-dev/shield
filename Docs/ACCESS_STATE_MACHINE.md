# Máquina de estados de acceso

## Precedencia

1. Entitlement de pago activo verificado por RevenueCat, o derecho vitalicio CloudKit validado en producción → `purchased` / FULL.
2. RevenueCat mantiene activo el entitlement durante cualquier gracia real confirmada → FULL. Un billing retry sin entitlement activo no lo crea.
3. Acceso temporal FULL aún vigente (3 días naturales **y** menos de 2 exportaciones limpias protegidas).
4. Paywall obligatorio al cumplirse cualquiera de los dos límites (3 días naturales o 2 exportaciones limpias protegidas). No hay una ventana temporal de solo lectura; la recuperación mínima de datos propios está disponible desde el hard paywall.
5. Problemas de persistencia/verificación usan estados seguros que nunca crean otro periodo.

## Flujo

```mermaid
stateDiagram-v2
    [*] --> verifying
    verifying --> purchased: CustomerInfo / derecho verificado
    verifying --> newUserNotice: sin compra + cohorte nueva + almacenamiento disponible
    verifying --> existingUserNotice: sin compra + cohorte Free anterior
    verifying --> storageUnavailable: Keychain inaccesible/corrupto
    newUserNotice --> temporaryFullAccess: aceptar y guardar registro · 3 días / 2 exportaciones
    existingUserNotice --> temporaryFullAccess: aceptar y guardar registro · 3 días / 2 exportaciones
    temporaryFullAccess --> purchased: compra / restore válida
    temporaryFullAccess --> mandatoryPaywall: expiran los 3 días o se usan 2 exportaciones limpias
    mandatoryPaywall --> purchased: compra / restore válida
    mandatoryPaywall --> mandatoryPaywall: recuperar/ver/exportar/eliminar datos
    storageUnavailable --> purchased: restauración verificada
    storageUnavailable --> storageUnavailable: recuperar datos en solo lectura
```

## Capacidades

| Estado | FULL de producto | Ver/exportar/eliminar datos propios | Compra/restore/gestión | Legal/soporte/apariencia | Escrituras del producto y sync |
|---|---:|---:|---:|---:|---:|
| `purchased` | Sí | Sí | Sí | Sí | Sí, según capacidades contratadas |
| `temporaryFullAccess` | Sí | Sí | Sí | Sí | Sí, igual que Premium pagado |
| `mandatoryPaywall` | No | Sí, con herramientas mínimas | Lifetime y restore | Sí | No |
| `verifying` | No hasta confirmar | Sí por ruta de recuperación | Sí | Sí | No |
| `storageUnavailable` | No se inicia acceso nuevo | Sí cuando haya datos legibles | Sí | Sí | No |
| Aviso nuevo/legacy | Aún no | Sí, con ruta propia | Sí | Sí | No hasta que se guarde la aceptación |

`AccessPolicy` resuelve autorización; `AccessCapability` es la matriz común. `PremiumManager.isPro` es una proyección del acceso FULL y solo se usa para mostrar/coordinar funciones, no como autorización persistida. Las operaciones de `AppState` y `CloudSyncManager` también guardan capacidades.

## Tiempo y persistencia

- `AccessConfiguration` concede **3 días naturales o 2 exportaciones limpias protegidas** (lo que ocurra antes) a todas las cohortes. El paywall obligatorio empieza al cumplirse cualquiera de los dos límites; la recuperación mínima de documentos sigue disponible desde el paywall.
- Persistencia monótona en 3 capas (`AccessRecord` v5): Keychain (`kSecAttrAccessibleAfterFirstUnlock`), iCloud KVS (`NSUbiquitousKeyValueStore`, clave `maskid.commercialAccess.v5`, sin contenido documental) y StoreKit 2 `AppTransaction.shared` (`originalPurchaseDate`, para `originalAppVersion >= "1.2.0"`). Reinstalar o borrar la app no reinicia el periodo ni el contador de exportaciones (`freeExportsUsed`).
- `Date` almacena un instante absoluto (UTC internamente); el vencimiento suma días calendario usando el calendario/zona local al activar para respetar días naturales/DST.
- `lastTrustedAt` solo avanza (`max(candidate, lastTrustedAt)`) y se persiste como máximo una vez por hora para reducir escrituras. El adelanto del reloj puede caducar antes el periodo; el retroceso no lo reinicia.
- `noticeVersion` y `noticeAcceptedAt` versionan el aviso aceptado. No se emite un evento de analítica al pulsar activar.
- El estado de compra es distinto al estado temporal. El botón de acceso temporal no llama a StoreKit ni a RevenueCat para comprar.
- Las migraciones de esquemas anteriores (v1–v4) conservan la fecha de inicio y caducidad ya guardadas (`feedbackExtensionGrantedAt` se mantiene solo para decodificar v2–v4; la extensión por feedback de +15 días se eliminó en 1.2.0). Reinstalar o aceptar otra vez no crea una fecha de inicio nueva ni reinicia `freeExportsUsed`.
