import CoreGraphics
import Foundation
import RevenueCat
import StoreKitTest
import Testing
@testable import Shield

@Suite("Redaction persistence")
struct RedactionCodingTests {
    @Test("A redaction round-trips without changing geometry or style")
    func redactionRoundTrip() throws {
        let original = Redaction(
            rect: CGRect(x: 0.125, y: 0.25, width: 0.5, height: 0.125),
            style: .block
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Redaction.self, from: data)

        #expect(decoded == original)
    }

    @Test("Every mask style remains Codable", arguments: MaskStyle.allCases)
    func everyMaskStyleRoundTrips(_ style: MaskStyle) throws {
        let data = try JSONEncoder().encode(style)
        let decoded = try JSONDecoder().decode(MaskStyle.self, from: data)

        #expect(decoded == style)
    }

    @Test("Normalized geometry clamps invalid and overflowing rectangles")
    func normalizedGeometryClampsRectangles() {
        let overflow = NormalizedDocumentGeometry.rect(
            CGRect(x: 0.92, y: -0.4, width: 0.5, height: 2)
        )
        #expect(overflow.minX >= 0)
        #expect(overflow.minY >= 0)
        #expect(overflow.maxX <= 1)
        #expect(overflow.maxY <= 1)

        let invalid = NormalizedDocumentGeometry.rect(
            CGRect(x: .nan, y: .infinity, width: -.infinity, height: .nan)
        )
        #expect(invalid.minX.isFinite)
        #expect(invalid.minY.isFinite)
        #expect(invalid.width >= 0.02)
        #expect(invalid.height >= 0.02)
    }

    @Test("A drag is committed as one reversible history transaction")
    @MainActor
    func dragHistoryTransaction() {
        let initial = Redaction(
            rect: CGRect(x: 0.1, y: 0.1, width: 0.2, height: 0.1),
            style: .block
        )
        let document = DocumentItem(
            kind: .photo,
            title: "History",
            imageFileName: "fixture.jpg",
            pageRedactions: [DocumentPageRedactions(pageIndex: 0, redactions: [initial])]
        )
        let viewModel = EditorViewModel(doc: document)

        viewModel.beginRedactionTransform()
        viewModel.resizeRedaction(
            id: initial.id,
            newRect: CGRect(x: 0.25, y: 0.3, width: 0.35, height: 0.2)
        )
        viewModel.resizeRedaction(
            id: initial.id,
            newRect: CGRect(x: 0.4, y: 0.45, width: 0.4, height: 0.25)
        )

        #expect(viewModel.canUndo == false)
        viewModel.commitRedactionTransform()
        #expect(viewModel.canUndo)

        viewModel.undo()
        #expect(viewModel.redactions == [initial])
        viewModel.redo()
        #expect(viewModel.redactions.first?.rect == CGRect(x: 0.4, y: 0.45, width: 0.4, height: 0.25))
    }
}

@Suite("Shield Pro catalog")
struct ShieldProductCatalogTests {
    @Test("Only Lifetime is purchasable while legacy identifiers remain recognizable")
    func purchasableProductIdentifiers() {
        #expect(ShieldProduct.purchasableProducts.map(\.rawValue) == [
            "com.romerodev.shield.pro.lifetime.unlock"
        ])
        #expect(ShieldProduct.allCases.map(\.rawValue) == [
            "com.romerodev.shield.pro.monthly",
            "com.romerodev.shield.pro.annual",
            "com.romerodev.shield.pro.annual.event",
            "com.romerodev.shield.pro.lifetime.unlock"
        ])
    }

    @Test("Savings use the current monthly, annual, and lifetime prices")
    func savingsPercentages() {
        #expect(PremiumManager.savingsPercent(referencePrice: Decimal(string: "35.88")!, offerPrice: Decimal(string: "29.99")!) == 16)
        #expect(PremiumManager.savingsPercent(referencePrice: Decimal(string: "59.98")!, offerPrice: Decimal(string: "49.99")!) == 17)
    }

    @Test(
        "The current RevenueCat Offering resolves against the local StoreKit catalog",
        .enabled(if: ProcessInfo.processInfo.environment["RUN_REVENUECAT_INTEGRATION_TESTS"] == "1")
    )
    @MainActor
    func revenueCatOfferingPackages() async throws {
        #if targetEnvironment(simulator)
        let configurationURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Shield/Resources/Shield.storekit")
        let session = try SKTestSession(contentsOf: configurationURL)
        session.disableDialogs = true

        PremiumManager.configureRevenueCat()
        let currentOffering = try await Purchases.shared.offerings().current

        #expect(currentOffering?.availablePackages.map(\.storeProduct.productIdentifier) == [
            "com.romerodev.shield.pro.lifetime.unlock"
        ])
        #endif
    }
}

@Suite("Free and Pro contract")
struct FreeProContractTests {
    @Test("Professional redaction modes are the only mode-level Pro gates")
    func professionalModesRequirePro() {
        #expect(RedactionMode.legal.requiresPro)
        #expect(RedactionMode.health.requiresPro)
        #expect(RedactionMode.banking.requiresPro)
        #expect(!RedactionMode.rental.requiresPro)
        #expect(!RedactionMode.travel.requiresPro)
        #expect(!RedactionMode.job.requiresPro)
        #expect(!RedactionMode.verify.requiresPro)
    }

    @Test("Advanced editor tools are the only tool-level Pro gates")
    func advancedEditorToolsRequirePro() {
        #expect(EditorPanel.watermark.requiresPro)
        #expect(EditorPanel.adjust.requiresPro)
        for free in [EditorPanel.detect, .cover, .purpose, .pages] { #expect(!free.requiresPro) }
    }

    @Test("Contextual paywall triggers expose the feature that caused them")
    func contextualPaywallFeatures() {
        #expect(PaywallTrigger.accessRequired.featureKey == "document_processing")
        #expect(PaywallTrigger.styleLocked.featureKey == "advanced_styles")
        #expect(PaywallTrigger.settingsUpgrade.featureKey == "premium_workflow")
        #expect(PaywallTrigger.manual.featureKey == nil)
    }
}

@Suite("Shield public URLs")
struct ShieldPublicURLTests {
    @Test("Spanish and English pages map to their localized public routes")
    func localizedRoutes() {
        let expectedSpanish = [
            "https://romerodevstudio.com/apps/maskid/",
            "https://romerodevstudio.com/apps/maskid/privacidad/",
            "https://romerodevstudio.com/apps/maskid/terminos/",
            "https://romerodevstudio.com/apps/maskid/suscripciones/",
            "https://romerodevstudio.com/apps/maskid/soporte/",
            "https://romerodevstudio.com/apps/maskid/faq/"
        ]
        let expectedEnglish = [
            "https://romerodevstudio.com/en/apps/maskid/",
            "https://romerodevstudio.com/en/apps/maskid/privacy/",
            "https://romerodevstudio.com/en/apps/maskid/terms/",
            "https://romerodevstudio.com/en/apps/maskid/subscriptions/",
            "https://romerodevstudio.com/en/apps/maskid/support/",
            "https://romerodevstudio.com/en/apps/maskid/faq/"
        ]

        #expect(ShieldPublicPage.allCases.map { $0.localizedURL(for: .es).absoluteString } == expectedSpanish)
        #expect(ShieldPublicPage.allCases.map { $0.localizedURL(for: .en).absoluteString } == expectedEnglish)
    }

    @Test("Every page has the stable compatibility route")
    func compatibilityRoutes() {
        let expected = [
            "https://romerodevstudio.com/apps/maskid/",
            "https://romerodevstudio.com/apps/maskid/privacidad/",
            "https://romerodevstudio.com/apps/maskid/terminos/",
            "https://romerodevstudio.com/apps/maskid/suscripciones/",
            "https://romerodevstudio.com/apps/maskid/soporte/",
            "https://romerodevstudio.com/apps/maskid/faq/"
        ]

        #expect(ShieldPublicPage.allCases.map { $0.compatibilityURL.absoluteString } == expected)
    }
}

@Suite("Editor unsaved changes")
struct EditorChangeTrackingTests {
    @MainActor
    @Test("Opening, looking around and saving never count as a change", arguments: [0, 1, 7])
    func openingIsNotAChange(storedCount: Int) throws {
        let mask = Redaction(rect: CGRect(x: 0.1, y: 0.2, width: 0.3, height: 0.1))
        let empty = DocumentPageRedactions(pageIndex: 0, redactions: [])
        let masked = DocumentPageRedactions(pageIndex: 1, redactions: [mask])
        for pages in [[], [empty], [masked], [masked, empty], [empty, masked]] {
            var document = DocumentItem(
                kind: .photo, title: "Changes", imageFileName: "a.jpg", pageFileNames: ["a.jpg", "b.jpg"], pageRedactions: pages
            )
            document.redactionCount = storedCount
            let reopened = try JSONDecoder().decode(DocumentItem.self, from: JSONEncoder().encode(document))
            for source in [document, reopened] {
                let viewModel = EditorViewModel(doc: source)
                #expect(viewModel.changeCount == 0)
                _ = viewModel.documentSnapshot
                viewModel.goToPage(1)
                viewModel.goToPage(0)
                #expect(viewModel.changeCount == 0, "\(pages.count) pages, stored count \(storedCount)")

                viewModel.addRedaction(mask)
                #expect(viewModel.changeCount == 1)
                viewModel.markSaved()
                #expect(viewModel.changeCount == 0)
            }
        }
    }

    @MainActor
    @Test("Keeping what was read does not save the person's edits")
    func readingIsSavedApartFromEdits() {
        let viewModel = EditorViewModel(doc: DocumentItem(kind: .photo, title: "Reading", imageFileName: "a.jpg"))
        viewModel.addRedaction(Redaction(rect: CGRect(x: 0.1, y: 0.2, width: 0.3, height: 0.1)))
        var fields = viewModel.doc.fields
        fields.fullName = "GARCÍA"
        viewModel.updateOCRFields(fields)

        #expect(viewModel.readingSnapshot.fields.fullName == "GARCÍA")
        #expect(viewModel.readingSnapshot.redactions(for: 0).isEmpty)
        viewModel.markReadingSaved()
        #expect(viewModel.hasUnsavedChanges)
    }

    @MainActor
    @Test("Watermark color and recipient changes participate in Undo equality")
    func watermarkColorAndRecipientUndo() {
        let viewModel = EditorViewModel(doc: DocumentItem(kind: .photo, title: "WM", imageFileName: "a.jpg"))
        let first = Watermark(text: "COPY", opacity: 0.25, isRepeating: true, colorHex: "000000", recipient: "Bank")
        let second = Watermark(text: "COPY", opacity: 0.25, isRepeating: true, colorHex: "FF3B30", recipient: "Landlord")
        viewModel.setWatermark(first)
        viewModel.setWatermark(second)
        #expect(viewModel.canUndo)
        viewModel.undo()
        #expect(viewModel.watermark?.colorHex == "000000")
        #expect(viewModel.watermark?.recipient == "Bank")
    }

    @MainActor
    @Test("Inspector nudge records Undo and unsaved changes")
    func inspectorNudgeRecordsUndo() {
        let initial = Redaction(rect: CGRect(x: 0.2, y: 0.2, width: 0.2, height: 0.1), style: .block)
        let doc = DocumentItem(
            kind: .photo,
            title: "Nudge",
            imageFileName: "a.jpg",
            pageRedactions: [DocumentPageRedactions(pageIndex: 0, redactions: [initial])]
        )
        let viewModel = EditorViewModel(doc: doc)
        viewModel.activeRedactionID = initial.id
        viewModel.nudgeActiveRedaction(dx: 0.05)
        #expect(viewModel.canUndo)
        #expect(viewModel.hasUnsavedChanges)
        viewModel.undo()
        #expect(viewModel.redactions == [initial])
    }
}

@Suite("Reform 1.2.0 regressions")
struct Reform120RegressionTests {
    @Test("Purpose shortcuts and categories preselect matching scan formats")
    func shortcutPreferredScanTypes() {
        #expect(RedactionMode.rental.preferredScanType == .identity)
        #expect(RedactionMode.verify.preferredScanType == .identity)
        #expect(RedactionMode.travel.preferredScanType == .passport)
        #expect(RedactionMode.job.preferredScanType == .a4Document)
        #expect(RedactionMode.legal.preferredScanType == .a4Document)
        #expect(RedactionMode.banking.preferredScanType == .a4Document)
        #expect(RedactionMode.health.preferredScanType == .a4Document)

        #expect(DocumentCategory.driving.preferredScanType == .drivingLicense)
        #expect(DocumentCategory.travel.preferredScanType == .passport)
        #expect(DocumentCategory.work.preferredScanType == .a4Document)
        #expect(DocumentCategory.finance.preferredScanType == .a4Document)
        #expect(DocumentCategory.health.preferredScanType == .a4Document)
        #expect(DocumentCategory.identity.preferredScanType == .identity)
    }

    @Test("MRZ expiration years like 2036 resolve to 2036 instead of 1936")
    func mrzExpirationCentury() {
        #expect(OCRService.normalizeMRZDate("360514", isExpiration: true) == "14/05/2036")
        #expect(OCRService.normalizeMRZDate("900314", isExpiration: false) == "14/03/1990")
    }

    @Test("MRZ names split surnames and given names with comma separator")
    func mrzNameSplit() {
        #expect(OCRService.parseMRZName("GARCIA<LOPEZ<<MARIA<ISABEL<<<<") == "GARCIA LOPEZ, MARIA ISABEL")
        #expect(OCRService.parseMRZName("MILLER<<JORDAN<<<<") == "MILLER, JORDAN")
    }

    @Test("Selecting base theme works even outside the October event window")
    @MainActor
    func selectBaseOutsideEventWindow() {
        let suite = "com.romerodev.shield.test.theme.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let coordinator = SeasonalThemeCoordinator(userDefaults: defaults)
        #expect(coordinator.select(.manual(.base)))
        #expect(coordinator.activeThemeID == .base)
    }

    @Test("Exporting an image with a .secure mask passes ExportVerifier with zero residual text")
    func secureMaskImageExportVerifies() async throws {
        let doc = DocumentItem(
            kind: .dniESP,
            title: "Secure Export Test",
            imageFileName: nil
        )
        let redactions = [
            Redaction(rect: CGRect(x: 0.25, y: 0.35, width: 0.50, height: 0.20), style: .secure)
        ]
        let exported = try await ExportEngine.exportAsImage(
            doc: doc,
            imageFileName: nil,
            redactions: redactions,
            watermark: nil,
            scale: 1.0
        )
        defer { try? FileManager.default.removeItem(at: exported.url) }
        #expect(exported.report.isVerified)
        #expect(FileManager.default.fileExists(atPath: exported.url.path))
    }
}
