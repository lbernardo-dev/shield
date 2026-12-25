import SwiftUI

@main
struct ShieldApp: App {
  @StateObject private var appState = AppState()
  @StateObject private var seasonalThemes = SeasonalThemeCoordinator.shared
  @State private var languageManager = LanguageManager.shared
  @Environment(\.scenePhase) private var scenePhase

  init() {
    AppRelease.establishBaseline(
      previousVersion: AppEngagementRuntime.installMetadataStore.lastKnownVersion
    )
    _ = AppEngagementRuntime.metadata
    FirebaseIntegration.configure()
    PremiumManager.configureRevenueCat()
    ShieldMetricSubscriber.shared.subscribe()
    SubscriptionLifecycleObserver.shared.start()
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environmentObject(appState)
        .environmentObject(seasonalThemes)
        .environment(languageManager)
        .environment(\.locale, Locale(identifier: languageManager.current.rawValue))
        .preferredColorScheme(appState.requestedScheme)
        .onChange(of: scenePhase) { _, newPhase in
          if newPhase == .active { consumeSystemRequest() }
        }
        .onOpenURL { url in
          if url.isFileURL {
            let didAccess = url.startAccessingSecurityScopedResource()
            defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
            appState.pendingSharedImportURLs.append(url)
            appState.requestOpenCapture()
          } else if url.scheme == "maskid", url.host == "theme" {
            if let rawID = url.pathComponents.dropFirst().first,
              let themeID = SeasonalThemeID(rawValue: rawID)
            {
              appState.pendingThemeDeepLink = themeID
              appState.requestOpenTab(.settings)
            }
          } else if url.scheme == "shield" {
            switch url.host {
            case "capture":
              appState.requestOpenCapture()
            case "library":
              appState.requestOpenTab(.library)
            case "vault":
              appState.requestOpenTab(.vault)
            case "preset":
              let preset = url.pathComponents.dropFirst().first?.lowercased()
              switch preset {
              case "verify", "dni", "id": appState.pendingRedactionMode = .verify
              case "job", "payroll", "nomina": appState.pendingRedactionMode = .job
              case "rental", "alquiler": appState.pendingRedactionMode = .rental
              case "banking": appState.pendingRedactionMode = .banking
              case "travel", "viaje": appState.pendingRedactionMode = .travel
              case "legal": appState.pendingRedactionMode = .legal
              case "health", "salud": appState.pendingRedactionMode = .health
              default: break
              }
              appState.requestOpenCapture()
            default:
              break
            }
          }
        }
        .onReceive(NotificationCenter.default.publisher(for: ShieldSystemRequestStore.didRequest)) { _ in
          // Widgets, controls and Siri run their action after the app is already active.
          consumeSystemRequest()
        }
        .onChange(of: appState.showCapture || appState.selectedDoc != nil) { _, isBusy in
          // Shared while something else was open: it comes next.
          if !isBusy {
            // Leaving without adding anything drops the choice, so it never lands on another document.
            appState.pendingRedactionMode = nil
            appState.pendingMaskStyle = nil
          }
          if !isBusy, !appState.pendingSharedImportURLs.isEmpty {
            appState.requestOpenCapture()
          }
        }
        .onAppear(perform: consumeSystemRequest)
    }
  }

  private func consumeSystemRequest() {
    #if DEBUG
      // Deterministic UI scenes must open their requested surface directly.
      // An unsigned simulator build cannot resolve the App Group container,
      // which would otherwise present a misleading shared-import error over
      // the scene under review. Production launches keep the normal intake.
      guard !ASOScreenshotMode.isEnabled else { return }
    #endif
    SharedImportStore.removeExpiredCopies()
    if ShieldSystemRequestStore.consume(.presetVerify) {
      appState.pendingRedactionMode = .verify
      appState.requestOpenCapture()
    } else if ShieldSystemRequestStore.consume(.presetJob) {
      appState.pendingRedactionMode = .job
      appState.requestOpenCapture()
    } else if ShieldSystemRequestStore.consume(.presetRental) {
      appState.pendingRedactionMode = .rental
      appState.requestOpenCapture()
    } else if ShieldSystemRequestStore.consume(.openCapture)
      || consumeLegacySystemRequest(key: "shield.intent.openCapture")
    {
      UserDefaults.standard.removeObject(forKey: "shield.intent.openCapture")
      appState.requestOpenCapture()
    }
    if ShieldSystemRequestStore.consume(.openVault)
      || consumeLegacySystemRequest(key: "shield.intent.openVault")
    {
      UserDefaults.standard.removeObject(forKey: "shield.intent.openVault")
      appState.requestOpenTab(.vault)
    }
    consumeSharedImport()
  }

  private func consumeLegacySystemRequest(key: String) -> Bool {
    UserDefaults.standard.bool(forKey: key)
  }

  private func consumeSharedImport() {
    do {
      let (files, unreadable) = try SharedImportStore.takePending()
      if unreadable > 0 {
        appState.pendingSharedImportError = LanguageManager.shared.capture("share_error_unreadable")
      }
      guard !files.isEmpty || unreadable > 0 else { return }
      appState.pendingSharedImportURLs += files
      if appState.selectedDoc == nil { appState.requestOpenCapture() }
      AppState.trackEvent("share_extension_started", properties: ["source": "share_sheet"])
    } catch SharedImportStoreError.appGroupUnavailable {
      // A local simulator or unsigned development build may not have the
      // App Group entitlement. There can be no readable extension inbox,
      // so an ordinary app launch should not turn that into an import
      // failure alert over the initial scene.
      return
    } catch {
      let storeError = (error as? SharedImportStoreError) ?? .encryptionFailed
      appState.pendingSharedImportError = LanguageManager.shared.capture(storeError.messageKey)
      if appState.selectedDoc == nil { appState.requestOpenCapture() }
      AppState.trackEvent(
        "share_extension_failed",
        properties: [
          "source": "share_sheet",
          "error_type": String(describing: type(of: error)),
        ])
    }
  }
}
