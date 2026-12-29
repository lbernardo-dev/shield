# Máquina de estados de acceso

## Precedencia

1. Entitlement de pago activo verificado por RevenueCat, o derecho vitalicio CloudKit validado en producción → `purchased` / FULL.
2. RevenueCat mantiene activo el entitlement durante cualquier gracia real confirmada → FULL. Un billing retry sin entitlement activo no lo crea.
3. Acceso temporal FULL aún vigente (menos de 3 documentos protegidos exportados, sin límite de días).
4. Paywall obligatorio al exportar el tercer documento protegido. Volver a exportar el mismo, o exportar sin nada tapado, no cuenta. No hay una ventana temporal de solo lectura; la recuperación mínima de datos propios está disponible desde el hard paywall.
5. Problemas de persistencia/verificación usan estados seguros que nunca crean otro periodo.

## Flujo

```mermaid
stateDiagram-v2
    [*] --> verifying
    verifying --> purchased: CustomerInfo / derecho verificado
    verifying --> newUserNotice: sin compra + cohorte nueva + almacenamiento disponible
    verifying --> existingUserNotice: sin compra + cohorte Free anterior
    verifying --> storageUnavailable: Keychain inaccesible/corrupto
    newUserNotice --> temporaryFullAccess: aceptar y guardar registro · 3 documentos
    existingUserNotice --> temporaryFullAccess: aceptar y guardar registro · 3 documentos
    temporaryFullAccess --> purchased: compra / restore válida
    temporaryFullAccess --> mandatoryPaywall: se exporta el tercer documento protegido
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

- `AccessConfiguration` concede **3 documentos protegidos, sin límite de días**, a todas las cohortes. La última copia gratis se puede compartir antes de que aparezca la compra; la recuperación mínima de documentos sigue disponible desde el paywall.
- Persistencia en 2 capas (`AccessRecord` v6): Keychain (`kSecAttrAccessibleAfterFirstUnlock`) e iCloud KVS (`NSUbiquitousKeyValueStore`, clave `maskid.commercialAccess.v6`, sin contenido documental: solo los identificadores internos aleatorios de los documentos que cuentan). Los registros se unen, nunca se restan: reinstalar o usar otro dispositivo no devuelve documentos.
- `noticeVersion` y `noticeAcceptedAt` versionan el aviso aceptado. No se emite un evento de analítica al pulsar activar.
- El estado de compra es distinto al estado temporal. El botón de acceso temporal no llama a StoreKit ni a RevenueCat para comprar.
- Los registros v1–v5 contaban días. Quien no haya comprado empieza la prueba por documentos una vez, desde el aviso; la compra permanente observada se conserva.
