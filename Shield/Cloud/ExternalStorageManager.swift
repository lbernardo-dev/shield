import SwiftUI
import UniformTypeIdentifiers

// MARK: - ExternalStorageProvider

enum ExternalStorageProvider: String, CaseIterable, Identifiable {
  case iCloudDrive
  case googleDrive
  case dropbox
  case oneDrive

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .iCloudDrive: return "iCloud Drive"
    case .googleDrive: return "Google Drive"
    case .dropbox: return "Dropbox"
    case .oneDrive: return "OneDrive"
    }
  }

  var icon: String {
    switch self {
    case .iCloudDrive: return "icloud.fill"
    case .googleDrive: return "g.circle.fill"
    case .dropbox: return "shippingbox.fill"
    case .oneDrive: return "cloud.fill"
    }
  }

  var iconColor: String {
    switch self {
    case .iCloudDrive: return "0A84FF"
    case .googleDrive: return "4285F4"
    case .dropbox: return "0061FF"
    case .oneDrive: return "0364B8"
    }
  }
}

// MARK: - ExternalStoragePickerSheet

/// Opens cloud documents exclusively through Apple's sandboxed Files picker so
/// iCloud Drive, Google Drive, Dropbox, OneDrive, and other installed providers
/// work immediately without OAuth verification errors or stored account tokens.
struct ExternalStoragePickerSheet: View {
  @Binding var isPresented: Bool
  var initialProvider: ExternalStorageProvider? = nil
  var onImportURLs: ([URL]) -> Void

  @Environment(\.colorScheme) private var scheme
  @State private var showDocPicker = false

  init(
    isPresented: Binding<Bool>,
    initialProvider: ExternalStorageProvider? = nil,
    onImportURLs: @escaping ([URL]) -> Void
  ) {
    self._isPresented = isPresented
    self.initialProvider = initialProvider
    self.onImportURLs = onImportURLs
  }

  init(
    isPresented: Binding<Bool>,
    initialProvider: ExternalStorageProvider? = nil,
    onImport: @escaping (URL) -> Void
  ) {
    self.init(
      isPresented: isPresented,
      initialProvider: initialProvider,
      onImportURLs: { urls in
        if let first = urls.first {
          onImport(first)
        }
      }
    )
  }

  var body: some View {
    NavigationStack {
      ZStack {
        SeasonalThemeBackdrop()

        ScrollView(showsIndicators: false) {
          VStack(spacing: ShieldTheme.s4) {
            heroCard

            ShieldButton(
              label: LanguageManager.shared.common("cloud_open_files_cta"),
              icon: "folder.fill",
              action: openFiles
            )
            .accessibilityIdentifier("cloud.picker.openFiles")

            providersCard

            Label(
              LanguageManager.shared.common("cloud_provider_setup_hint"),
              systemImage: "info.circle"
            )
            .shieldFont(12)
            .foregroundStyle(ShieldTheme.secondary(scheme))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, ShieldTheme.s1)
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
    .presentationDetents([.medium, .large])
    .presentationDragIndicator(.visible)
    .onAppear {
      DirectCloudStorageManager.shared.purgeLegacyTokens()
    }
    .sheet(isPresented: $showDocPicker) {
      FilesPickerView(allowsMultipleSelection: true) { urls in
        showDocPicker = false
        guard !urls.isEmpty else { return }
        isPresented = false
        onImportURLs(urls)
      } onCancel: {
        showDocPicker = false
      }
    }
  }

  private var heroCard: some View {
    VStack(spacing: ShieldTheme.s3) {
      CharacterSpot(mood: .listening, size: 108, alwaysUnlessHidden: true) {
        Image(systemName: "icloud.and.arrow.down")
          .font(.system(size: 40, weight: .light))
          .foregroundStyle(ShieldTheme.accentColor(scheme))
          .accessibilityHidden(true)
      }
      Text(LanguageManager.shared.common("cloud_native_privacy_desc"))
        .shieldFont(15)
        .foregroundStyle(ShieldTheme.secondary(scheme))
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity)
    .padding(ShieldTheme.s4)
    .shieldSettingsCard()
  }

  private var providersCard: some View {
    VStack(spacing: 0) {
      ForEach(ExternalStorageProvider.allCases) { provider in
        providerRow(provider)
        if provider != ExternalStorageProvider.allCases.last {
          SettingsRowDivider(inset: 60)
        }
      }
    }
    .shieldSettingsCard()
  }

  private func providerRow(_ provider: ExternalStorageProvider) -> some View {
    Button(action: openFiles) {
      HStack(spacing: ShieldTheme.s3) {
        SettingsIconBadge(icon: provider.icon, color: Color(hex: provider.iconColor), size: 36)

        VStack(alignment: .leading, spacing: 2) {
          Text(provider.displayName)
            .shieldFont(16, weight: .semibold)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .lineLimit(1)
          Text(LanguageManager.shared.common("cloud_provider_via_files"))
            .shieldFont(13)
            .foregroundStyle(ShieldTheme.secondary(scheme))
        }
        .multilineTextAlignment(.leading)

        Spacer(minLength: 0)

        Image(systemName: "chevron.right")
          .font(.system(size: 13, weight: .semibold))
          .foregroundStyle(ShieldTheme.tertiary(scheme))
      }
      .padding(.horizontal, ShieldTheme.s4)
      .padding(.vertical, ShieldTheme.s3)
      .frame(minHeight: 56)
      .contentShape(.rect)
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityIdentifier("cloud.provider.\(provider.rawValue)")
  }

  private func openFiles() {
    showDocPicker = true
  }
}
