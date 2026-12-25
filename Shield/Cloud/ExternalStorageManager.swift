import SwiftUI
import UniformTypeIdentifiers

// MARK: - ExternalStorageProvider

enum ExternalStorageProvider: String, CaseIterable, Identifiable {
  case googleDrive
  case dropbox

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .googleDrive: return "Google Drive"
    case .dropbox: return "Dropbox"
    }
  }

  var icon: String {
    switch self {
    case .googleDrive: return "g.circle.fill"
    case .dropbox: return "shippingbox.fill"
    }
  }

  var iconColor: String {
    switch self {
    case .googleDrive: return "4285F4"
    case .dropbox: return "0061FF"
    }
  }

}

// MARK: - ExternalStoragePickerView
// Direct providers authenticate with OAuth 2.0 + PKCE and browse their remote
// APIs. Files remains a separate system File Provider integration.

struct ExternalStoragePickerSheet: View {
  @StateObject private var pm = PremiumManager.shared
  @ObservedObject private var cloudStorage = DirectCloudStorageManager.shared
  @Binding var isPresented: Bool
  var initialProvider: ExternalStorageProvider? = nil
  var onImport: (URL) -> Void

  @Environment(\.colorScheme) private var scheme
  @State private var showDocPicker = false
  @State private var showPaywall = false
  @State private var selectedProvider: ExternalStorageProvider?

  init(
    isPresented: Binding<Bool>,
    initialProvider: ExternalStorageProvider? = nil,
    onImport: @escaping (URL) -> Void
  ) {
    self._isPresented = isPresented
    self.initialProvider = initialProvider
    self.onImport = onImport
    self._selectedProvider = State(initialValue: initialProvider)
  }

  var body: some View {
    Group {
      if let provider = selectedProvider {
        CloudProviderBrowserView(
          provider: provider,
          onImport: { url in
            selectedProvider = nil
            isPresented = false
            onImport(url)
          },
          onDismiss: {
            if initialProvider != nil {
              isPresented = false
            } else {
              selectedProvider = nil
            }
          },
          onOpenFiles: {
            showDocPicker = true
          }
        )
      } else {
        pickerListView
      }
    }
    .presentationDetents(selectedProvider == nil ? [.medium] : [.large])
    .presentationDragIndicator(.visible)
    .sheet(isPresented: $showDocPicker) {
      FilesPickerView(allowsMultipleSelection: false) { urls in
        guard let url = urls.first else {
          showDocPicker = false
          return
        }
        showDocPicker = false
        isPresented = false
        onImport(url)
      } onCancel: {
        showDocPicker = false
      }
    }
    .sheet(isPresented: $showPaywall) {
      PaywallView(isPresented: $showPaywall, trigger: .settingsUpgrade)
    }
  }

  private var pickerListView: some View {
    NavigationStack {
      ZStack {
        SeasonalThemeBackdrop()

        ScrollView(showsIndicators: false) {
          VStack(spacing: ShieldTheme.s4) {
            if !pm.isPro {
              proGate
            } else {
              providerList
            }
          }
          .padding(.horizontal, ShieldTheme.s4)
          .padding(.vertical, ShieldTheme.s4)
        }
      }
      .navigationTitle(LanguageManager.shared.common("cloud_import_title"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(LanguageManager.shared.common("common_close"), systemImage: "xmark") {
            isPresented = false
          }
          .foregroundStyle(ShieldTheme.primary(scheme))
        }
      }
    }
  }

  private var proGate: some View {
    VStack(spacing: ShieldTheme.s4) {
      Image(systemName: "icloud.and.arrow.down")
        .font(.system(size: 40, weight: .light))
        .foregroundStyle(ShieldTheme.accentColor(scheme))
      Text(LanguageManager.shared.common("cloud_pro_desc"))
        .shieldFont(15)
        .foregroundStyle(ShieldTheme.secondary(scheme))
        .multilineTextAlignment(.center)
      ShieldButton(label: LanguageManager.shared.paywall("paywall_unlock_pro"), icon: "sparkles") {
        showPaywall = true
      }
    }
    .padding(ShieldTheme.s4)
    .shieldSettingsCard()
  }

  private var providerList: some View {
    VStack(alignment: .leading, spacing: ShieldTheme.s3) {
      VStack(spacing: 0) {
        providerRow(
          icon: "folder.fill",
          color: ShieldTheme.accentColor(scheme),
          name: LanguageManager.shared.common("cloud_files_title"),
          subtitle: LanguageManager.shared.common("cloud_files_subtitle"),
          isConnected: true
        ) {
          showDocPicker = true
        }

        SettingsRowDivider(inset: 60)

        ForEach(ExternalStorageProvider.allCases) { provider in
          providerRow(
            icon: provider.icon,
            color: Color(hex: provider.iconColor),
            name: provider.displayName,
            subtitle: providerSubtitle(provider),
            isConnected: cloudStorage.isConnected(provider)
          ) {
            selectedProvider = provider
          }
          if provider != ExternalStorageProvider.allCases.last {
            SettingsRowDivider(inset: 60)
          }
        }
      }
      .shieldSettingsCard()

      Label(
        LanguageManager.shared.common("cloud_provider_setup_hint"),
        systemImage: "info.circle"
      )
      .shieldFont(12)
      .foregroundStyle(ShieldTheme.secondary(scheme))
      .fixedSize(horizontal: false, vertical: true)
      .padding(.horizontal, ShieldTheme.s1)
    }
  }

  private func providerSubtitle(_ provider: ExternalStorageProvider) -> String {
    if !cloudStorage.isConfigured(provider) {
      return LanguageManager.shared.common("cloud_configuration_required")
    }
    return cloudStorage.isConnected(provider)
      ? LanguageManager.shared.common("cloud_connected")
      : LanguageManager.shared.common("cloud_tap_to_connect")
  }

  @ViewBuilder
  private func providerRow(
    icon: String, color: Color, name: String, subtitle: String,
    isConnected: Bool, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: ShieldTheme.s3) {
        SettingsIconBadge(icon: icon, color: color, size: 36)

        VStack(alignment: .leading, spacing: 2) {
          Text(name)
            .shieldFont(16, weight: .semibold)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .lineLimit(1)
          Text(subtitle)
            .shieldFont(13)
            .foregroundStyle(ShieldTheme.secondary(scheme))
        }
        .multilineTextAlignment(.leading)

        Spacer(minLength: 0)

        if isConnected {
          Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(ShieldTheme.tertiary(scheme))
        } else {
          Text(LanguageManager.shared.common("cloud_connect"))
            .shieldFont(13, weight: .semibold)
            .foregroundStyle(ShieldTheme.accentColor(scheme))
        }
      }
      .padding(.horizontal, ShieldTheme.s4)
      .padding(.vertical, ShieldTheme.s3)
      .frame(minHeight: 56)
      .contentShape(.rect)
    }
    .buttonStyle(ScaleButtonStyle())
  }
}

private struct CloudProviderBrowserView: View {
  let provider: ExternalStorageProvider
  let onImport: (URL) -> Void
  var onDismiss: (() -> Void)? = nil
  var onOpenFiles: (() -> Void)? = nil

  @Environment(\.dismiss) private var dismiss
  @ObservedObject private var manager = DirectCloudStorageManager.shared
  @State private var folders: [CloudRemoteItem] = []
  @State private var items: [CloudRemoteItem] = []
  @State private var isLoading = true
  @State private var failure: CloudProviderFailure?

  private var language: AppLanguage { LanguageManager.shared.current }

  var body: some View {
    NavigationStack {
      Group {
        if isLoading {
          ProgressView(LanguageManager.shared.common("cloud_connecting"))
        } else if let failure {
          CloudConnectionRecoveryView(
            provider: provider,
            failure: failure,
            onRetry: { Task { await loadCurrentFolder(forceReconnect: true) } },
            onChooseAnotherProvider: {
              if let onDismiss {
                onDismiss()
              } else {
                dismiss()
              }
            },
            onOpenFiles: onOpenFiles
          )
        } else if items.isEmpty {
          ContentUnavailableView(
            LanguageManager.shared.common("cloud_no_compatible_documents"),
            systemImage: "folder"
          )
        } else {
          List(items) { item in
            Button {
              Task { await open(item) }
            } label: {
              HStack(spacing: 12) {
                Image(systemName: item.isFolder ? "folder.fill" : fileIcon(item))
                  .foregroundStyle(
                    item.isFolder ? Color(hex: provider.iconColor) : ShieldTheme.accent
                  )
                  .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                  Text(item.name)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                  if let size = item.size, !item.isFolder {
                    Text(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
                      .font(.caption)
                      .foregroundStyle(.secondary)
                  }
                }
                Spacer()
                if item.isFolder {
                  Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                }
              }
              .contentShape(.rect)
            }
          }
          .listStyle(.plain)
        }
      }
      .navigationTitle(folders.last?.name ?? provider.displayName)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button {
            if folders.isEmpty {
              if let onDismiss {
                onDismiss()
              } else {
                dismiss()
              }
            } else {
              folders.removeLast()
              Task { await loadCurrentFolder() }
            }
          } label: {
            Label(
              folders.isEmpty
                ? LanguageManager.shared.common("common_close")
                : LanguageManager.shared.common("cloud_browser_back"),
              systemImage: folders.isEmpty ? "xmark" : "chevron.left"
            )
          }
          .accessibilityIdentifier("cloud.browser.back")
        }
        if manager.isConnected(provider) {
          ToolbarItem(placement: .topBarTrailing) {
            Button(LanguageManager.shared.common("cloud_disconnect"), role: .destructive) {
              manager.disconnect(provider)
              if let onDismiss {
                onDismiss()
              } else {
                dismiss()
              }
            }
          }
        }
      }
    }
    .task { await loadCurrentFolder() }
  }

  private func loadCurrentFolder(forceReconnect: Bool = false) async {
    isLoading = true
    failure = nil
    do {
      if forceReconnect { manager.disconnect(provider) }
      if !manager.isConnected(provider) {
        try await manager.connect(provider)
      }
      items = try await manager.listItems(for: provider, folder: folders.last)
    } catch {
      failure = CloudProviderFailure(error)
    }
    isLoading = false
  }

  private func open(_ item: CloudRemoteItem) async {
    if item.isFolder {
      folders.append(item)
      await loadCurrentFolder()
      return
    }
    isLoading = true
    do {
      let url = try await manager.download(item, from: provider)
      onImport(url)
    } catch {
      failure = CloudProviderFailure(error)
      isLoading = false
    }
  }

  private func fileIcon(_ item: CloudRemoteItem) -> String {
    item.name.lowercased().hasSuffix(".pdf") ? "doc.richtext.fill" : "photo.fill"
  }
}

private enum CloudProviderFailure: Equatable {
  case cancelled
  case unavailable
  case sessionExpired
  case unsupportedFile
  case connection

  init(_ error: Error) {
    guard let cloudError = error as? DirectCloudError else {
      self = .connection
      return
    }
    switch cloudError {
    case .authorizationCancelled:
      self = .cancelled
    case .providerNotConfigured:
      self = .unavailable
    case .missingRefreshToken:
      self = .sessionExpired
    case .unsupportedFile:
      self = .unsupportedFile
    case .invalidAuthorizationResponse, .invalidServerResponse:
      self = .connection
    }
  }

  var messageKey: String {
    switch self {
    case .cancelled: "cloud_cancelled_message"
    case .unavailable: "cloud_unavailable_message"
    case .sessionExpired: "cloud_session_expired_message"
    case .unsupportedFile: "cloud_unsupported_file_message"
    case .connection: "cloud_connection_problem_message"
    }
  }
}

private struct CloudConnectionRecoveryView: View {
  let provider: ExternalStorageProvider
  let failure: CloudProviderFailure
  let onRetry: () -> Void
  let onChooseAnotherProvider: () -> Void
  var onOpenFiles: (() -> Void)? = nil

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var isFloating = false

  private var isCancellation: Bool { failure == .cancelled }

  var body: some View {
    VStack(spacing: 0) {
      Spacer(minLength: 36)

      illustration
        .padding(.bottom, 28)

      Text(
        LanguageManager.shared.common(
          isCancellation ? "cloud_cancelled_title" : "cloud_connection_problem_title"
        )
      )
      .shieldFont(24, weight: .bold, design: .rounded)
      .foregroundStyle(ShieldTheme.textPrimary)
      .multilineTextAlignment(.center)

      Text(LanguageManager.shared.common(failure.messageKey))
        .shieldFont(15, weight: .regular)
        .foregroundStyle(ShieldTheme.textSecondary)
        .multilineTextAlignment(.center)
        .lineSpacing(3)
        .padding(.top, 9)
        .padding(.horizontal, 30)

      if provider == .googleDrive {
        Label(
          LanguageManager.shared.common("cloud_google_files_tip"), systemImage: "info.circle.fill"
        )
        .shieldFont(13)
        .foregroundStyle(ShieldTheme.textSecondary)
        .padding(12)
        .background(ShieldTheme.surface2, in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 24)
        .padding(.top, 10)
      }

      VStack(spacing: 12) {
        Button(action: onRetry) {
          Label(
            LanguageManager.shared.common("cloud_retry_connection"),
            systemImage: "arrow.clockwise"
          )
          .shieldFont(15, weight: .bold)
          .frame(maxWidth: .infinity)
          .frame(height: 50)
          .background(ShieldTheme.accent)
          .foregroundStyle(ShieldTheme.accentText)
          .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("cloud.recovery.retry")

        if let onOpenFiles {
          Button(action: onOpenFiles) {
            HStack(spacing: 8) {
              Image(systemName: "folder.fill")
                .foregroundStyle(Color(hex: "FFD60A"))
              Text(
                LanguageManager.shared.settings("cloud_import_from_ios_files")
              )
              .shieldFont(14, weight: .semibold)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(ShieldTheme.surface2)
            .foregroundStyle(ShieldTheme.textPrimary)
            .clipShape(RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(ScaleButtonStyle())
          .accessibilityIdentifier("cloud.recovery.openFiles")
        }

        Button(action: onChooseAnotherProvider) {
          Text(LanguageManager.shared.common("cloud_choose_provider"))
            .shieldFont(14, weight: .semibold)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .foregroundStyle(ShieldTheme.textSecondary)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("cloud.recovery.chooseProvider")
      }
      .padding(.top, 24)
      .padding(.horizontal, 28)

      Spacer(minLength: 28)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background {
      RadialGradient(
        colors: [Color(hex: provider.iconColor).opacity(0.10), .clear],
        center: .center,
        startRadius: 12,
        endRadius: 260
      )
      .ignoresSafeArea()
    }
    .onAppear {
      guard !reduceMotion else { return }
      isFloating = true
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(isCancellation ? "cloud.recovery.cancelled" : "cloud.recovery.problem")
  }

  private var illustration: some View {
    ZStack {
      Circle()
        .fill(Color(hex: provider.iconColor).opacity(0.10))
        .frame(width: 136, height: 136)

      Circle()
        .stroke(Color(hex: provider.iconColor).opacity(0.22), lineWidth: 1)
        .frame(width: 112, height: 112)

      Circle()
        .fill(Color(hex: provider.iconColor).opacity(0.7))
        .frame(width: 7, height: 7)
        .offset(x: -58, y: -35)

      Circle()
        .fill(ShieldTheme.accent.opacity(0.8))
        .frame(width: 5, height: 5)
        .offset(x: 61, y: 29)

      RoundedRectangle(cornerRadius: 22)
        .fill(Color(hex: provider.iconColor))
        .frame(width: 76, height: 76)
        .shadow(color: Color(hex: provider.iconColor).opacity(0.28), radius: 18, y: 10)
        .overlay {
          Image(systemName: provider.icon)
            .shieldFont(31, weight: .semibold)
            .foregroundStyle(.white)
        }

      Image(
        systemName: isCancellation
          ? "arrow.uturn.backward.circle.fill" : "wifi.exclamationmark.circle.fill"
      )
      .shieldFont(29, weight: .bold)
      .symbolRenderingMode(.palette)
      .foregroundStyle(ShieldTheme.accentText, ShieldTheme.accentInk)
      .background(Circle().fill(ShieldTheme.surface1).padding(2))
      .offset(x: 36, y: 36)
      .symbolEffect(.bounce, value: isFloating)
    }
    .offset(y: isFloating ? -5 : 5)
    .scaleEffect(isFloating ? 1.02 : 0.98)
    .animation(
      reduceMotion ? nil : .easeInOut(duration: 1.8).repeatForever(autoreverses: true),
      value: isFloating
    )
    .accessibilityHidden(true)
  }
}
