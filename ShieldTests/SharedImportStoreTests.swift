import Foundation
import Testing
import UniformTypeIdentifiers
@testable import Shield

@Suite("Encrypted Share Extension inbox")
struct SharedImportStoreTests {
    @Test("Shared payload encrypts metadata and content and round-trips")
    func encryptedPayloadRoundTrip() throws {
        let sensitive = Data("ES12 3456 7890 1234 5678 9012".utf8)
        let payload = SharedImportPayload(
            originalFileName: "Nomina-Ana-Garcia.pdf",
            typeIdentifier: "com.adobe.pdf",
            createdAt: Date(timeIntervalSince1970: 1234),
            data: sensitive
        )
        let key = Data(repeating: 0xA5, count: 32)
        let encrypted = try SharedImportCryptor.seal(payload, keyData: key)

        #expect(encrypted != sensitive)
        #expect(encrypted.range(of: sensitive) == nil)
        #expect(encrypted.range(of: Data(payload.originalFileName.utf8)) == nil)
        #expect(try SharedImportCryptor.open(encrypted, keyData: key) == payload)
    }

    @Test("Tampering is rejected")
    func tamperingFailsAuthentication() throws {
        let payload = SharedImportPayload(
            originalFileName: "document.jpg",
            typeIdentifier: "public.image",
            createdAt: .now,
            data: Data([1, 2, 3, 4])
        )
        let key = Data(repeating: 0x5A, count: 32)
        var encrypted = try SharedImportCryptor.seal(payload, keyData: key)
        encrypted[encrypted.index(before: encrypted.endIndex)] ^= 0xFF

        #expect(throws: (any Error).self) {
            _ = try SharedImportCryptor.open(encrypted, keyData: key)
        }
    }

    @Test("Share handoff accepts only PDF and image type families")
    func supportedTypeIdentifiersAreBounded() {
        #expect(SharedImportStore.validatedTypeIdentifier(UTType.pdf.identifier) == UTType.pdf.identifier)
        #expect(SharedImportStore.validatedTypeIdentifier(UTType.jpeg.identifier) == UTType.jpeg.identifier)
        #expect(SharedImportStore.validatedTypeIdentifier(UTType.png.identifier) == UTType.png.identifier)
        #expect(SharedImportStore.validatedTypeIdentifier(UTType.audio.identifier) == nil)
        #expect(SharedImportStore.validatedTypeIdentifier("public.data") == nil)
    }

    @Test("Unsupported Share handoff type is rejected before enqueue")
    func unsupportedTypeCannotEnterInbox() {
        #expect(throws: SharedImportStoreError.self) {
            try SharedImportStore.enqueue(
                data: Data([0x01]),
                fileName: "voice.m4a",
                typeIdentifier: UTType.audio.identifier
            )
        }
    }

    @Test("Errors shown to people come from the catalog in both languages")
    func errorsAreLocalized() {
        for error in [SharedImportStoreError.unsupportedFile, .fileTooLarge, .encryptionFailed] {
            for language in [AppLanguage.en, .es] {
                #expect(LanguageManager.shared.t(error.messageKey, table: "Capture", language: language) != error.messageKey)
            }
        }
    }

    @Test("Everything shared is handed over once, in order, with its own name, and leaves when it is read")
    func severalSharedFiles() throws {
        SharedImportStore.removeEverything()
        try SharedImportStore.enqueue(data: Data([1]), fileName: "Contrato.pdf", typeIdentifier: UTType.pdf.identifier)
        try SharedImportStore.enqueue(data: Data([2]), fileName: "Anexo.png", typeIdentifier: UTType.png.identifier)
        SharedImportStore.removeExpiredCopies()

        let pending = try SharedImportStore.takePending()
        #expect(pending.files.map(\.lastPathComponent) == ["Contrato.pdf", "Anexo.png"])
        #expect(pending.unreadable == 0)
        #expect(try SharedImportStore.takePending().files.isEmpty)
        pending.files.forEach(SharedImportStore.removeTemporaryFile)
        #expect(pending.files.allSatisfy { !FileManager.default.fileExists(atPath: $0.path) })
    }
}
