import Foundation

/// Cleans up legacy OAuth tokens left behind by earlier builds.
/// Cloud document imports now go exclusively through Apple's sandboxed Files picker,
/// so MaskID never requests third-party account access or stores provider tokens.
@MainActor
final class DirectCloudStorageManager: ObservableObject {
  static let shared = DirectCloudStorageManager()

  private let tokenService = "com.romerodev.shield.cloud-oauth"
  private let legacyAccounts = ["googleDrive", "dropbox"]

  private init() {
    purgeLegacyTokens()
  }

  func purgeLegacyTokens() {
    for account in legacyAccounts {
      KeychainStore.delete(service: tokenService, account: account)
    }
  }

  func isConfigured(_ provider: ExternalStorageProvider) -> Bool {
    false
  }

  func isConnected(_ provider: ExternalStorageProvider) -> Bool {
    false
  }

  func disconnect(_ provider: ExternalStorageProvider) {
    purgeLegacyTokens()
  }
}
