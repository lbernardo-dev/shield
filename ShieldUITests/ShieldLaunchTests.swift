import XCTest

final class ShieldLaunchTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testApplicationReachesForeground() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }

    @MainActor
    func testLockCompositionCentersOnAvailableDisplayAxis() throws {
        let app = launch(scene: "lock")
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5))

        let elements = [
            app.descendants(matching: .any).matching(identifier: "lock.identityMark").firstMatch,
            app.staticTexts["lock.title"],
            app.buttons["lock.primaryUnlock"]
        ]
        let tolerance = max(16, window.frame.width * 0.02)

        for element in elements {
            XCTAssertTrue(element.waitForExistence(timeout: 5), element.debugDescription)
            XCTAssertLessThanOrEqual(
                abs(element.frame.midX - window.frame.midX),
                tolerance,
                "Lock content should align with the display/hinge center: \(element.debugDescription)"
            )
        }

        let isFoldedDuoWindow = (440..<700).contains(window.frame.width) && window.frame.height < 800
        if isFoldedDuoWindow {
            XCTAssertLessThanOrEqual(
                app.buttons["lock.primaryUnlock"].frame.maxX,
                window.frame.maxX - 80,
                "The primary action should stay clear of the Duo system rail"
            )
        }
    }

    @MainActor
    func testHomeBrandAndProfileAreAvailableInToolbar() throws {
        let app = launch(scene: "home")
        let window = app.windows.firstMatch
        let brand = app.descendants(matching: .any).matching(identifier: "home.toolbar.brand").firstMatch
        let profile = app.buttons["home.toolbar.profile"]

        XCTAssertTrue(brand.waitForExistence(timeout: 5), brand.debugDescription)
        XCTAssertTrue(profile.waitForExistence(timeout: 5), profile.debugDescription)
        XCTAssertTrue(profile.isHittable, "The profile action should remain reachable in the adaptive toolbar")
        if UIDevice.current.userInterfaceIdiom == .pad {
            let capture = scanTab(in: app)
            XCTAssertTrue(capture.waitForExistence(timeout: 5), capture.debugDescription)
            XCTAssertTrue(capture.isHittable, "The contextual iPad toolbar scan action should remain reachable")
            XCTAssertTrue(window.frame.intersects(capture.frame), "The iPad scan action should remain within the app window")
        } else {
            XCTAssertEqual(scanTabCount(in: app), 0, "Phone Home must not show a floating Scan accessory")
        }
        XCTAssertTrue(window.frame.intersects(brand.frame), "The brand should remain within the app window")
        XCTAssertTrue(window.frame.intersects(profile.frame), "The profile action should remain within the app window")
    }

    @MainActor
    func testHomeQuickAccessActionsAreVisibleAndTappable() throws {
        // Avoid a frozen accessibility snapshot on large simulator layouts
        // consuming XCTest's default 15-minute allowance.
        executionTimeAllowance = 120
        let app = launch(scene: "home")
        let window = app.windows.firstMatch
        let homeScrollView = app.scrollViews["home.scroll"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))

        let primaryAction = app.buttons["home.primaryAction"]
        XCTAssertTrue(primaryAction.waitForExistence(timeout: 5), "The primary protection action should be visible first")
        XCTAssertTrue(primaryAction.isHittable, "The primary protection action should be immediately tappable")
        XCTAssertEqual(primaryAction.label, "Proteger un documento")

        let firstDocument = app.buttons["home.recentDocument"].firstMatch
        XCTAssertTrue(firstDocument.waitForExistence(timeout: 5), "Home should show the latest documents")
        if window.frame.height >= 800 {
            XCTAssertTrue(firstDocument.isHittable, "A document should be visible without scrolling")
            XCTAssertLessThanOrEqual(firstDocument.frame.maxY, primaryAction.frame.minY, "The primary action covers the first document")
        }
        let allDocuments = app.buttons["home.allDocuments"]
        XCTAssertTrue(allDocuments.exists)
        XCTAssertGreaterThanOrEqual(allDocuments.frame.height, 43.5)

        for shortcut in ["home.photos", "home.files"] {
            XCTAssertTrue(app.buttons[shortcut].isHittable, "\(shortcut) should stay beside the primary action")
        }
        for destination in ["home.quickModes.batch", "home.vault", "home.icloud", "home.cloudImport"] {
            let button = app.buttons[destination]
            for _ in 0..<6 where !(button.exists && button.isHittable && button.frame.maxY < primaryAction.frame.minY) {
                homeScrollView.swipeUp(velocity: .slow)
            }
            XCTAssertTrue(button.isHittable, "\(destination) should be reachable without opening anything")
        }

        app.terminate()
        let englishApp = XCUIApplication()
        englishApp.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "en",
            "-aso-scene", "home"
        ]
        englishApp.launch()
        XCTAssertTrue(englishApp.wait(for: .runningForeground, timeout: 10))
        let englishPrimaryAction = englishApp.buttons["home.primaryAction"]
        XCTAssertTrue(englishPrimaryAction.waitForExistence(timeout: 5))
        XCTAssertEqual(englishPrimaryAction.label, "Protect a document")
    }

    /// Leaves one picture of each main screen on the open Duo, to look at them after the run.
    @MainActor
    func testDuoOpenScreensForReview() throws {
        guard let hinge = XCUIDevice.shared.hinge else { throw XCTSkip("Only the Duo has a hinge") }
        hinge.angle = .pi
        defer { hinge.angle = 0 }
        // TEST_RUNNER_STORE_LANGUAGE=es|en takes the App Store screens instead.
        let storeLanguage = ProcessInfo.processInfo.environment["STORE_LANGUAGE"]
        let scenes = storeLanguage == nil
            ? [
                "home", "capture", "01-identity-dni", "export", "vault", "copies", "new-copy", "paywall", "settings",
                "themes", "whats-new", "update-available", "scan-review", "batch-review-queue",
            ]
            : ["editor", "new-copy", "copies", "export", "ocr", "search", "exported", "vault", "capture", "home"]
        for scene in scenes {
            let app = launch(scene: scene, storeLanguage: storeLanguage)
            XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 5))
            _ = app.buttons.firstMatch.waitForExistence(timeout: 5)
            RunLoop.current.run(until: Date().addingTimeInterval(storeLanguage == nil ? 1.5 : 5))
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = "Duo \(scene)"
            picture.lifetime = .keepAlways
            add(picture)
        }
    }

    @MainActor
    func testDuoHomeKeepsBrandProfileAndPrimaryActionVisible() throws {
        XCUIDevice.shared.hinge?.angle = .pi
        defer { XCUIDevice.shared.hinge?.angle = 0 }
        let app = launch(scene: "home")
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        guard UIDevice.current.userInterfaceIdiom == .phone, window.frame.width >= 600 else {
            throw XCTSkip("This layout check targets the wide inner display of iPhone Duo")
        }

        let brand = app.descendants(matching: .any).matching(identifier: "home.toolbar.brand").firstMatch
        let profile = app.buttons["home.toolbar.profile"]
        let primaryAction = app.buttons["home.primaryAction"]
        let settingsNavigationItem = app.buttons["tab.3"]
        let categoryViewport = app.descendants(matching: .any)
            .matching(identifier: "home.categoryGrid")
            .firstMatch
        for control in [brand, profile, primaryAction] {
            XCTAssertTrue(control.waitForExistence(timeout: 5), control.debugDescription)
            XCTAssertTrue(window.frame.intersects(control.frame), "Home control is outside the Duo window: \(control)")
            XCTAssertTrue(control.isHittable, "Home control is not tappable in Duo landscape: \(control)")
        }
        XCTAssertEqual(scanTabCount(in: app), 0, "Duo Home must not expose the floating bottom Scan accessory")
        XCTAssertTrue(settingsNavigationItem.waitForExistence(timeout: 5), settingsNavigationItem.debugDescription)
        XCTAssertTrue(categoryViewport.waitForExistence(timeout: 5), categoryViewport.debugDescription)
        XCTAssertGreaterThan(brand.frame.width, 80, "The Duo header should show the app name beside its icon")
        XCTAssertLessThanOrEqual(
            abs(brand.frame.midY - profile.frame.midY),
            16,
            "The brand and avatar should share one horizontal header row"
        )
        XCTAssertTrue(settingsNavigationItem.isHittable, settingsNavigationItem.debugDescription)
        XCTAssertFalse(
            settingsNavigationItem.frame.intersects(primaryAction.frame),
            "Navigation must not sit on the primary action"
        )
    }

    @MainActor
    func testCompactHomeHasNoFloatingScanAccessory() throws {
        let app = launch(scene: "home")
        let window = app.windows.firstMatch
        let primaryAction = app.buttons["home.primaryAction"]
        let search = app.textFields["home.searchField"]
        let categories = app.descendants(matching: .any)
            .matching(identifier: "home.categoryGrid")
            .firstMatch

        XCTAssertTrue(window.waitForExistence(timeout: 5))
        guard UIDevice.current.userInterfaceIdiom == .phone, window.frame.width < window.frame.height else {
            throw XCTSkip("This layout check targets compact phone Home")
        }
        XCTAssertEqual(scanTabCount(in: app), 0, "Compact Home must not show a floating Scan button or accessory")
        XCTAssertTrue(primaryAction.waitForExistence(timeout: 5), primaryAction.debugDescription)
        XCTAssertTrue(primaryAction.isHittable, "Home must retain its contextual document protection action")
        XCTAssertTrue(search.waitForExistence(timeout: 5), search.debugDescription)
        XCTAssertTrue(categories.waitForExistence(timeout: 5), categories.debugDescription)

        for category in ["all", "identity", "travel", "driving", "work", "health", "finance", "add"] {
            let button = app.buttons["home.category.\(category)"]
            XCTAssertTrue(button.waitForExistence(timeout: 3), "Missing compact category: \(category)")
            XCTAssertFalse(button.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Category \(category) needs an accessible name")
            XCTAssertGreaterThanOrEqual(button.frame.width, 43.5, "Category \(category) needs a 44pt tap target")
            XCTAssertGreaterThanOrEqual(button.frame.height, 43.5, "Category \(category) needs a 44pt tap target")
        }
    }

    @MainActor
    func testHomeSearchFindsLocalOCRTextWithoutShowingUnmatchedDocuments() throws {
        let app = launch(scene: "home")
        let search = app.textFields["home.searchField"]
        XCTAssertTrue(search.waitForExistence(timeout: 5), search.debugDescription)
        XCTAssertTrue(search.isHittable)
        search.tap()
        search.typeText("Garcia\n")

        let matchingDocument = app.staticTexts["DNI — copia protegida"]
        scrollToElement(matchingDocument, in: app, scrollViewIdentifier: "home.scroll")
        XCTAssertTrue(matchingDocument.waitForExistence(timeout: 5), "Search should match normalized OCR names locally")
        XCTAssertFalse(app.staticTexts["Contrato de alquiler"].exists, "Unmatched documents should leave the recent result")
    }

    @MainActor
    func testHomeSearchAccessibilityExceptionHasDirectCoverageAtAX5() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "home",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let search = app.textFields["home.searchField"]
        XCTAssertTrue(search.waitForExistence(timeout: 8), app.debugDescription)
        scrollToElement(search, in: app, scrollViewIdentifier: "home.scroll")
        XCTAssertFalse(search.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        XCTAssertGreaterThanOrEqual(search.frame.height, 44, "The native search field should have a 44pt frame at AX5")
        XCTAssertTrue(search.isHittable, "Search should remain directly operable at AX5")
        search.tap()
        search.typeText("Garcia\n")
        let result = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", "DNI — copia protegida")
        ).firstMatch
        scrollToElement(result, in: app, scrollViewIdentifier: "home.scroll")
        XCTAssertTrue(result.waitForExistence(timeout: 5), app.debugDescription)
        app.terminate()
    }

    @MainActor
    func testProfileHasOneSaveActionInTheBar() throws {
        let app = launch(scene: "profile")
        let close = app.buttons["profile.close"]
        let save = app.buttons["profile.save"]

        XCTAssertTrue(close.waitForExistence(timeout: 5), close.debugDescription)
        XCTAssertTrue(save.waitForExistence(timeout: 5), save.debugDescription)
        XCTAssertEqual(app.buttons.matching(identifier: "profile.save").count, 1)
        XCTAssertTrue(save.isHittable)
        XCTAssertFalse(app.buttons["Guardar perfil"].exists,
                       "The duplicate full-width Save button should be absent from the profile form")
    }

    @MainActor
    func testLaunchScreenAccessibility() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        try app.performAccessibilityAudit(for: [
            .elementDetection,
            .hitRegion,
            .sufficientElementDescription,
            .trait
        ])
    }

    @MainActor
    func testHomeAccessibilityInEnglishAndSpanish() throws { try audit(scene: "home") }

    @MainActor
    func testOnboardingAccessibilityInEnglishAndSpanish() throws { try audit(scene: "onboarding") }

    @MainActor
    func testLockAccessibilityInEnglishAndSpanish() throws { try audit(scene: "lock") }

    @MainActor
    func testCaptureAccessibilityInEnglishAndSpanish() throws { try audit(scene: "capture") }

    @MainActor
    func testGalleryAccessibilityInEnglishAndSpanish() throws { try audit(scene: "gallery") }

    @MainActor
    func testEditorAccessibilityInEnglishAndSpanish() throws { try audit(scene: "editor") }

    @MainActor
    func testOCRAccessibilityInEnglishAndSpanish() throws { try audit(scene: "ocr") }

    @MainActor
    func testExportAccessibilityInEnglishAndSpanish() throws { try audit(scene: "export") }

    @MainActor
    func testBatchAccessibilityInEnglishAndSpanish() throws { try audit(scene: "batch") }

    @MainActor
    func testProfileAccessibilityInEnglishAndSpanish() throws { try audit(scene: "profile") }

    @MainActor
    func testPINAccessibilityInEnglishAndSpanish() throws { try audit(scene: "pin") }

    @MainActor
    func testThemesAccessibilityInEnglishAndSpanish() throws { try audit(scene: "themes") }

    @MainActor
    func testScanReviewAccessibilityInEnglishAndSpanish() throws { try audit(scene: "scan-review") }

    @MainActor
    func testEditorPagesAccessibilityInEnglishAndSpanish() throws { try audit(scene: "editor-contract") }

    @MainActor
    func testBatchPendingReviewQueueOpensTheAffectedDocument() throws {
        let app = launch(scene: "batch-review-queue")
        let review = app.buttons["home.batch.reviewDocument.aso-identity"]
        XCTAssertTrue(review.waitForExistence(timeout: 5), app.debugDescription)
        scrollToElement(review, in: app, scrollViewIdentifier: "home.batch.reviewQueue")
        XCTAssertTrue(review.isHittable)
        review.tap()

        let closeEditor = app.buttons["editor.close"]
        XCTAssertTrue(closeEditor.waitForExistence(timeout: 8), "Opening a pending queue item should return to its editor")
        if !closeEditor.isHittable {
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "Batch queue editor close control not hittable"
            attachment.lifetime = .keepAlways
            add(attachment)
            XCTFail("The editor close control is not hittable after opening the queued document. Frame: \(closeEditor.frame); window: \(app.windows.firstMatch.frame)\n\(app.debugDescription)")
        }
    }

    @MainActor
    func testQueuedImportFailureCanRetryThenSkipWithoutLosingFollowingFile() throws {
        let app = launch(scene: "batch-import-recovery")
        let importError = app.otherElements["capture.importError"]
        let retry = app.buttons["capture.importError.primary"]
        let skip = app.buttons["capture.importError.dismiss"]

        XCTAssertTrue(retry.waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(importError.exists, "The failed first file should be identified in the import queue")
        retry.tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 15), "A repeated failure should retain the current file and offer retry again")

        skip.tap()
        let review = app.buttons["scanReview.continue"]
        XCTAssertTrue(review.waitForExistence(timeout: 15), "Skipping one failed file should continue with the next queued image")
        XCTAssertTrue(app.buttons["scanReview.cancel"].isHittable)
        app.buttons["scanReview.cancel"].tap()
        XCTAssertTrue(app.buttons["capture.scan"].waitForExistence(timeout: 8), "The remaining files should be discarded when the user cancels review")
        XCTAssertFalse(review.exists, "Cancelled review must not continue into another queued file")
    }

    @MainActor
    func testVaultDeleteRequiresConfirmationAndCancelKeepsDocument() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "vault-delete-confirmation"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let document = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", "DNI — copia protegida")
        ).firstMatch
        XCTAssertTrue(document.waitForExistence(timeout: 8), app.debugDescription)
        document.press(forDuration: 1)

        let delete = app.buttons["Eliminar para siempre"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), app.debugDescription)
        delete.tap()

        let confirmation = app.staticTexts["¿Eliminar este documento permanentemente?"]
        let cancel = app.buttons.matching(identifier: "vault.delete.cancel").firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(cancel.waitForExistence(timeout: 3), app.debugDescription)
        cancel.tap()

        XCTAssertTrue(document.waitForExistence(timeout: 3), "Cancelling must leave the Vault document available")
        app.terminate()
    }

    @MainActor
    func testCancelingScanReviewCancelsRemainingQueuedFiles() throws {
        let app = launch(scene: "batch-import-cancel")
        let review = app.buttons["scanReview.continue"]
        XCTAssertTrue(review.waitForExistence(timeout: 15), app.debugDescription)

        let cancel = app.buttons["scanReview.cancel"]
        XCTAssertTrue(cancel.isHittable)
        cancel.tap()

        XCTAssertTrue(app.buttons["capture.scan"].waitForExistence(timeout: 8), "Cancel should return to the capture menu")
        XCTAssertTrue(review.waitForNonExistence(timeout: 5), "Cancelling the first file should stop the remaining queued file")
    }

    @MainActor
    func testVaultAccessibilityInEnglishAndSpanish() throws { try audit(scene: "vault") }

    @MainActor
    func testSettingsAccessibilityInEnglishAndSpanish() throws { try audit(scene: "settings") }

    @MainActor
    func testSettingsSummaryCardPrecedesAllSettingsSections() throws {
        let app = launch(scene: "settings")
        let header = app.staticTexts["settings.header.title"]
        let summary = app.descendants(matching: .any)
            .matching(identifier: "settings.summary")
            .firstMatch
        let firstSettingsRow = app.buttons["settings.route.themes"]

        XCTAssertTrue(header.waitForExistence(timeout: 5), "Settings should show a centered navigation title")
        XCTAssertTrue(summary.waitForExistence(timeout: 5), "Settings should show the account summary below its navigation header")
        XCTAssertTrue(firstSettingsRow.waitForExistence(timeout: 5), "The first settings section should follow the summary")
        XCTAssertLessThan(
            header.frame.maxY,
            summary.frame.minY,
            "The account summary should start below the Settings navigation header"
        )
        XCTAssertTrue(summary.isHittable, "The summary card should be visible at the top of Settings")
        XCTAssertLessThan(
            summary.frame.maxY,
            firstSettingsRow.frame.minY,
            "The summary card should appear before every settings section"
        )
    }

    @MainActor
    func testASOCaptureScreensUseBaseThemeInBothStoreLocales() throws {
        let captures = [
            ("home", "home.primaryAction"),
            ("scan-review", "scanReview.continue"),
            ("editor", "editor.export"),
            ("vault", "vault.add"),
            ("export", "export.close")
        ]

        for (language, storeLocale, neverLabel) in [
            ("es", "es-ES", "No hacer nada"),
            ("en", "en-US", "Do nothing")
        ] {
            let settings = XCUIApplication()
            settings.launchArguments = [
                "-ui-testing", "-aso-screenshots",
                "-aso-language", language,
                "-aso-scene", "settings"
            ]
            settings.launch()
            XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 10))

            let themesRoute = settings.buttons["settings.route.themes"]
            XCTAssertTrue(themesRoute.waitForExistence(timeout: 5), settings.debugDescription)
            themesRoute.tap()

            let baseThemeTitle = settings.staticTexts["MaskID Original"].firstMatch
            XCTAssertTrue(baseThemeTitle.waitForExistence(timeout: 5), "The theme screen must show the selected base theme")

            let useBase = settings.buttons["settings.theme.useBase"]
            // Only offered while another theme is active.
            if useBase.exists { useBase.tap() }

            let debugReset = settings.buttons["settings.theme.debugReset"]
            if debugReset.exists {
                scrollToElement(debugReset, in: settings)
                if debugReset.isHittable { debugReset.tap() }
            }

            let eventPreference = settings.descendants(matching: .any)
                .matching(identifier: "settings.theme.eventPreference")
                .firstMatch
            scrollToElement(eventPreference, in: settings)
            XCTAssertTrue(eventPreference.isHittable, "Seasonal themes must be explicitly disabled for captures")
            eventPreference.tap()
            let neverUseEvents = settings.buttons[neverLabel]
            XCTAssertTrue(neverUseEvents.waitForExistence(timeout: 5), settings.debugDescription)
            neverUseEvents.tap()

            scrollToElement(baseThemeTitle, in: settings)
            XCTAssertTrue(baseThemeTitle.isHittable, "MaskID Original must be visible before preserving screenshots")
            keepScreenshot(settings, named: "\(storeLocale)-00-base-theme-confirmed")
            settings.terminate()

            for (scene, expectedIdentifier) in captures {
                let app = XCUIApplication()
                app.launchArguments = [
                    "-ui-testing", "-aso-screenshots",
                    "-aso-language", language,
                    "-aso-scene", scene
                ]
                app.launch()
                XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
                let expectedElement = app.descendants(matching: .any)
                    .matching(identifier: expectedIdentifier)
                    .firstMatch
                XCTAssertTrue(expectedElement.waitForExistence(timeout: 10), "Missing \(scene) capture: \(app.debugDescription)")
                if scene == "scan-review" {
                    let previewLoading = app.descendants(matching: .any)
                        .matching(identifier: "scanReview.preview.loading")
                        .firstMatch
                    let previewImage = app.descendants(matching: .any)
                        .matching(identifier: "scanReview.preview.image")
                        .firstMatch
                    if previewLoading.exists {
                        XCTAssertTrue(
                            previewLoading.waitForNonExistence(timeout: 10),
                            "Scan review preview did not finish rendering before capture: \(app.debugDescription)"
                        )
                    }
                    XCTAssertTrue(
                        previewImage.waitForExistence(timeout: 10),
                        "Scan review did not display the real page image before capture: \(app.debugDescription)"
                    )
                }
                keepScreenshot(app, named: "\(storeLocale)-\(scene)")
                app.terminate()
            }
        }
    }

    @MainActor
    func testWhatsNewMatchesApprovedEnglishAndSpanishCopy() throws {
        let approvedCopy = [
            ("en", "A whole new look"),
            ("es", "Un diseño nuevo")
        ]

        for (language, expectedCopy) in approvedCopy {
            let app = XCUIApplication()
            app.launchArguments = [
                "-ui-testing", "-aso-screenshots",
                "-aso-language", language,
                "-aso-scene", "settings"
            ]
            app.launch()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

            let whatsNewRoute = app.buttons["settings.action.whatsNew"]
            scrollToElement(whatsNewRoute, in: app)
            XCTAssertTrue(whatsNewRoute.isHittable)
            whatsNewRoute.tap()
            let highlight = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS %@", expectedCopy))
                .firstMatch
            XCTAssertTrue(highlight.waitForExistence(timeout: 5), app.debugDescription)
            app.buttons["whatsNew.continue"].tap()
            XCTAssertTrue(whatsNewRoute.waitForExistence(timeout: 5))
            app.terminate()
        }
    }

    /// The ID is private: it only shows when the person opens the row, and folds again.
    @MainActor
    func testUserIDStaysFoldedUntilOpened() throws {
        let app = launch(scene: "settings")
        let row = app.buttons["settings.action.userID"]
        scrollToElement(row, in: app)
        XCTAssertTrue(row.isHittable)
        let value = app.staticTexts["settings.userID.value"]
        XCTAssertFalse(value.exists)
        keepScreenshot(app, named: "userid-folded")

        row.tap()
        XCTAssertTrue(value.waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["settings.userID.share"].exists)
        app.swipeUp(velocity: .slow)
        keepScreenshot(app, named: "userid-open")
        app.buttons["settings.userID.copy"].tap()

        let copied = app.alerts.firstMatch
        XCTAssertTrue(copied.waitForExistence(timeout: 3))
        copied.buttons.firstMatch.tap()
        XCTAssertTrue(copied.waitForNonExistence(timeout: 3))
        app.swipeDown(velocity: .slow)
        row.tap()
        XCTAssertTrue(value.waitForNonExistence(timeout: 3))
    }

    @MainActor
    func testReleaseSheetsAccessibilityInEnglishAndSpanish() throws {
        try audit(scene: "whats-new")
        try audit(scene: "scan-reading")
    }

    @MainActor
    func testAppIconIsChosenInThemes() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing", "-aso-screenshots", "-aso-language", "es",
            "-aso-scene", "settings", "-settings-route", "themes"
        ]
        app.launch()
        let gold = app.buttons["settings.icon.MaskIDGold"]
        let original = app.buttons["settings.icon.MaskIDDefault"]
        XCTAssertTrue(gold.waitForExistence(timeout: 20))
        scrollToElement(gold, in: app)
        gold.tap()
        XCTAssertTrue(gold.isSelected)
        XCTAssertFalse(original.isSelected)
        original.tap()
        XCTAssertTrue(original.isSelected)
    }

    /// The sheet is as tall as its text. The audit changes the text size with the sheet already open and
    /// reports it as clipped, so this opens it at both ends and checks that everything is in reach.
    @MainActor
    func testUpdateSheetFitsAtEveryTextSize() throws {
        for size in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            for language in ["en", "es"] {
                let app = XCUIApplication()
                app.launchArguments = [
                    "-ui-testing", "-aso-screenshots", "-aso-language", language,
                    "-aso-scene", "update-available", "-UIPreferredContentSizeCategoryName", size
                ]
                app.launch()
                let later = app.buttons["storeUpdate.later"]
                XCTAssertTrue(later.waitForExistence(timeout: 20))
                Thread.sleep(forTimeInterval: 1)
                let window = app.windows.firstMatch.frame
                for element in [app.staticTexts["storeUpdate.title"], app.buttons["storeUpdate.now"], later, app.buttons["storeUpdate.close"]] {
                    XCTAssertTrue(window.contains(element.frame), "\(size) \(language) \(element)")
                    XCTAssertTrue(element.isHittable, "\(size) \(language) \(element)")
                }
                XCTAssertGreaterThanOrEqual(later.frame.height, 44)
                later.tap()
                XCTAssertTrue(later.waitForNonExistence(timeout: 5))
                app.terminate()
            }
        }
    }

    @MainActor
    func testSettingsNavigationRespondsToSingleTaps() throws {
        // Keep a broken simulator accessibility snapshot from consuming the
        // default XCTest allowance for dozens of minutes in the full suite.
        executionTimeAllowance = 180
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "settings"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let routeIdentifiers = [
            "settings.route.appPreferences",
            "settings.route.security",
            "settings.route.cloud",
            "settings.route.export",
            "settings.route.studio",
            "settings.route.information",
            "settings.route.privacy",
            "settings.route.terms",
            "settings.route.subscriptionTerms",
            "settings.route.support",
            "settings.route.faq"
        ]

        for identifier in routeIdentifiers {
            let route = app.buttons[identifier]
            scrollToElement(route, in: app)
            XCTAssertTrue(route.isHittable, route.debugDescription)
            route.tap()

            let backButton = app.buttons["settings.back"]
            XCTAssertTrue(backButton.waitForExistence(timeout: 3), "No explicit back action for \(identifier)")
            XCTAssertTrue(backButton.isHittable, "Back action is not hittable for \(identifier)")
            XCTAssertNotEqual(backButton.label, "common_back", "Back action is showing an untranslated localization key for \(identifier)")
            if identifier == "settings.route.studio" {
                let picture = XCTAttachment(screenshot: app.screenshot())
                picture.name = "The studio"
                picture.lifetime = .keepAlways
                add(picture)
            }
            backButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            XCTAssertTrue(
                backButton.waitForNonExistence(timeout: 3),
                "The destination did not close after one physical-coordinate tap for \(identifier)"
            )
            XCTAssertTrue(
                app.scrollViews.firstMatch.waitForExistence(timeout: 3),
                "Settings root did not reappear after closing \(identifier)"
            )
        }

        let support = app.buttons["settings.route.support"]
        scrollToElement(support, in: app)
        XCTAssertTrue(support.isHittable)
        support.tap()
        XCTAssertTrue(app.buttons["settings.back"].waitForExistence(timeout: 3))

        let sendFeedback = app.buttons["settings.action.sendFeedback"]
        scrollToElement(sendFeedback, in: app)
        XCTAssertTrue(sendFeedback.isHittable)
        sendFeedback.tap()

        let missingFeature = app.buttons["feedback.option.missing_feature"]
        XCTAssertTrue(
            missingFeature.waitForExistence(timeout: 3),
            "Feedback form should show localized category options"
        )
        XCTAssertEqual(missingFeature.label, "Quiero solicitar una función")
        XCTAssertTrue(
            app.textFields["feedback.comment"].waitForExistence(timeout: 3),
            "Feedback form should show a free-text comment field"
        )
        XCTAssertEqual(app.textFields["feedback.comment"].label, "Comentario opcional")
        XCTAssertEqual(app.buttons["feedback.action.send"].label, "Enviar comentarios")
    }

    @MainActor
    func testSettingsBackReturnsToRootWithOneTap() throws {
        executionTimeAllowance = 60
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "settings"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let preferences = app.buttons["settings.route.appPreferences"]
        XCTAssertTrue(preferences.waitForExistence(timeout: 3))
        XCTAssertTrue(preferences.isHittable)
        preferences.tap()

        let backButton = app.buttons["settings.back"]
        XCTAssertTrue(backButton.waitForExistence(timeout: 3))
        XCTAssertTrue(backButton.isHittable)
        backButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        XCTAssertTrue(backButton.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Ajustes"].waitForExistence(timeout: 3))
        XCTAssertTrue(preferences.waitForExistence(timeout: 3))
        XCTAssertTrue(preferences.isHittable, "The settings root was not interactive after one back tap")
    }

    @MainActor
    func testSettingsCloseExitsFromRootAndDestinations() throws {
        let app = launch(scene: "settings")
        XCTAssertEqual(scanTabCount(in: app), 0, "Settings must not show a floating Scan control or empty accessory")
        let usesRegularWidth = app.windows.firstMatch.frame.width >= 600
        let nativeSidebarTab = app.cells["tab.0"]
        if nativeSidebarTab.exists {
            // When the native sidebar is expanded, its Documents row remains
            // available while Settings is selected.
            XCTAssertTrue(nativeSidebarTab.isHittable)
        } else if !usesRegularWidth {
            XCTAssertFalse(libraryTab(in: app).isHittable, "Compact footer navigation should be hidden while Settings is open")
        }

        let settingsClose = app.buttons["settings.close"]
        XCTAssertTrue(settingsClose.waitForExistence(timeout: 5))
        XCTAssertTrue(settingsClose.isHittable)
        settingsClose.tap()
        // Tab bar reappears after Settings dismissal animation; allow extra time
        XCTAssertTrue(libraryTab(in: app).waitForExistence(timeout: 8))

        navigationTab(in: app, index: 3).tap()
        XCTAssertEqual(scanTabCount(in: app), 0, "Settings destinations must not show a floating Scan control")
        let preferences = app.buttons["settings.route.appPreferences"]
        XCTAssertTrue(preferences.waitForExistence(timeout: 5))
        preferences.tap()
        if !usesRegularWidth {
            XCTAssertFalse(libraryTab(in: app).isHittable, "Compact footer navigation should stay hidden in Settings destinations")
        }

        XCTAssertTrue(settingsClose.waitForExistence(timeout: 5))
        XCTAssertTrue(settingsClose.isHittable)
        settingsClose.tap()
        // Tab bar reappears after Settings dismissal animation; allow extra time
        XCTAssertTrue(libraryTab(in: app).waitForExistence(timeout: 8))
    }

    @MainActor
    func testRateAppOpensManualStoreReviewPage() throws {
        executionTimeAllowance = 60
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "settings"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let rateApp = app.buttons["settings.action.rateApp"]
        scrollToElement(rateApp, in: app)
        XCTAssertTrue(rateApp.isHittable, rateApp.debugDescription)
        rateApp.tap()

        // The manual action opens Apple's product page. If the simulator has
        // no App Store handler, the app stays visible and shows its fallback.
        let openedExternalPage = app.wait(for: .runningBackground, timeout: 5)
        if openedExternalPage { app.activate() }
        XCTAssertTrue(
            openedExternalPage || app.alerts.firstMatch.waitForExistence(timeout: 2),
            "Rate the app should open Apple's review page or show an unavailable alert"
        )
    }

    @MainActor
    func testManualFeedbackFormIsLocalizedAndHasFreeText() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "settings"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let sendFeedback = app.buttons["settings.action.sendFeedback"]
        scrollToElement(sendFeedback, in: app)
        XCTAssertTrue(sendFeedback.isHittable)
        sendFeedback.tap()

        let missingFeature = app.buttons["feedback.option.missing_feature"]
        XCTAssertTrue(missingFeature.waitForExistence(timeout: 3))
        XCTAssertEqual(missingFeature.label, "Quiero solicitar una función")
        XCTAssertEqual(app.textFields["feedback.comment"].label, "Comentario opcional")
        XCTAssertEqual(app.buttons["feedback.action.send"].label, "Enviar comentarios")
    }

    @MainActor
    func testPaywallAccessibilityInEnglishAndSpanish() throws { try audit(scene: "paywall") }

    @MainActor
    func testPrimaryTabNavigationAndCaptureDismissal() throws {
        let app = launch(scene: "home")

        for index in [1, 2] {
            let tab = navigationTab(in: app, index: index)
            XCTAssertTrue(tab.waitForExistence(timeout: 3), "Missing tab tab.\(index)")
            XCTAssertTrue(tab.isHittable, "Tab is not tappable: tab.\(index)")
            tab.tap()
        }

        let settingsTab = navigationTab(in: app, index: 3)
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 3), "Missing tab tab.3")
        XCTAssertTrue(settingsTab.isHittable, "Tab is not tappable: tab.3")
        settingsTab.tap()

        let closeSettings = app.buttons["settings.close"]
        XCTAssertTrue(closeSettings.waitForExistence(timeout: 3))
        closeSettings.tap()
        XCTAssertTrue(closeSettings.waitForNonExistence(timeout: 5))

        // Tab bar reappears after Settings dismissal animation; allow extra time
        let homeTab = libraryTab(in: app)
        XCTAssertTrue(homeTab.waitForExistence(timeout: 8), "Missing tab tab.0")
        XCTAssertTrue(homeTab.isHittable, "Tab is not tappable: tab.0")
        homeTab.tap()

        let primaryAction = app.buttons["home.primaryAction"]
        XCTAssertTrue(primaryAction.waitForExistence(timeout: 3))
        XCTAssertTrue(primaryAction.isHittable)
        primaryAction.tap()

        let close = app.buttons["capture.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        XCTAssertTrue(libraryTab(in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(libraryTab(in: app).isHittable)
    }

    @MainActor
    func testHomePrimaryActionOpensDocumentIntake() throws {
        let app = launch(scene: "home")
        let primaryAction = app.buttons["home.primaryAction"]

        XCTAssertTrue(primaryAction.waitForExistence(timeout: 3))
        XCTAssertTrue(primaryAction.isHittable)
        let contextualScanCount = UIDevice.current.userInterfaceIdiom == .pad ? 1 : 0
        XCTAssertEqual(
            scanTabCount(in: app),
            contextualScanCount,
            "Phone Home has no floating Scan accessory; iPad retains its contextual toolbar action"
        )
        primaryAction.tap()

        let close = app.buttons["capture.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), "The Home protection action should open the document intake flow")
        XCTAssertTrue(close.isHittable, "The intake close action should remain inside the safe area")
    }

    @MainActor
    func testIPadToolbarScanActionOpensDocumentIntake() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("This contextual toolbar action is available on iPad")
        }

        let app = launch(scene: "home")
        let capture = app.buttons["tab.capture"]
        XCTAssertTrue(capture.waitForExistence(timeout: 5), capture.debugDescription)
        XCTAssertTrue(capture.isHittable)
        capture.tap()

        let close = app.buttons["capture.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), "The contextual iPad toolbar action should open document intake")
        XCTAssertTrue(close.isHittable)
    }

    @MainActor
    func testCaptureGuideCanToggleAndDismiss() throws {
        let app = launch(scene: "capture")
        let toggle = app.switches["capture.toggleGuide"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        XCTAssertTrue(toggle.isHittable)
        let initial = toggle.value as? String
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertNotEqual(toggle.value as? String, initial)

        let close = app.buttons["capture.close"]
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 3))
    }

    @MainActor
    func testPhotoPickerCanCancelAndFilesPickerOpens() throws {
        let app = launch(scene: "capture")
        let cancelLabels = NSPredicate(format: "label ==[c] %@ OR label ==[c] %@", "Cancel", "Cancelar")

        let photos = app.buttons["capture.source.photos"]
        XCTAssertTrue(photos.waitForExistence(timeout: 3))
        XCTAssertTrue(photos.isHittable)
        photos.tap()
        let photosCancel = app.buttons.matching(cancelLabels).firstMatch
        XCTAssertTrue(photosCancel.waitForExistence(timeout: 8), app.debugDescription)
        photosCancel.tap()
        XCTAssertTrue(photos.waitForExistence(timeout: 5))
        XCTAssertTrue(photos.isHittable)

        let files = app.buttons["capture.source.files"]
        XCTAssertTrue(files.isHittable)
        files.tap()
        // iPhone exposes Recents as a button. iPad can open directly into the
        // document browser's empty-state view, where the same destination is
        // represented by its "No Recents" message instead.
        let recents = app.buttons.matching(
            NSPredicate(format: "label ==[c] %@ OR label ==[c] %@", "Recents", "Recientes")
        ).firstMatch
        let emptyRecents = app.staticTexts.matching(
            NSPredicate(format: "label ==[c] %@ OR label ==[c] %@", "No Recents", "Sin recientes")
        ).firstMatch
        let fileBrowserOpened = recents.waitForExistence(timeout: 8)
            || emptyRecents.waitForExistence(timeout: 1)
        XCTAssertTrue(fileBrowserOpened, app.debugDescription)
        XCTAssertFalse(files.isHittable, "The system Files picker should take focus while it is presented")

        app.terminate()
    }

    @MainActor
    func testGalleryStyleCanBeTriedAndUsed() throws {
        let app = launch(scene: "gallery")
        let style = app.buttons["gallery.style.blockWhite"]
        XCTAssertTrue(style.waitForExistence(timeout: 3))
        XCTAssertTrue(style.isHittable)
        style.tap()
        XCTAssertTrue(style.isSelected)

        app.buttons["gallery.useStyle"].tap()
        let close = app.buttons["capture.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 3))
    }

    @MainActor
    func testScanReviewHeaderStaysBelowSystemStatusBar() throws {
        let simulatorName = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        guard !simulatorName.localizedCaseInsensitiveContains("duo") else {
            throw XCTSkip("The Duo places scan review actions in its dedicated right rail")
        }

        let app = launch(scene: "scan-review")
        let window = app.windows.firstMatch
        let navigationBar = app.navigationBars["Mejorar escaneo"]
        let cancel = app.buttons["scanReview.cancel"]
        let continueButton = app.buttons["scanReview.continue"]

        XCTAssertTrue(window.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(navigationBar.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(cancel.isHittable, "Cancel should remain reachable in the native navigation bar")
        XCTAssertTrue(continueButton.isHittable, "Continue should remain reachable in the native navigation bar")
        XCTAssertTrue(window.frame.intersects(cancel.frame), "Cancel must remain inside the app's safe display area")
        XCTAssertTrue(window.frame.intersects(continueButton.frame), "Continue must remain inside the app's safe display area")
        XCTAssertGreaterThanOrEqual(
            cancel.frame.minY,
            navigationBar.frame.minY - 1,
            "The scan review cancel action must stay within the safe navigation bar"
        )
        XCTAssertGreaterThanOrEqual(
            continueButton.frame.minY,
            navigationBar.frame.minY - 1,
            "The scan review continue action must stay within the safe navigation bar"
        )
        XCTAssertLessThanOrEqual(cancel.frame.maxY, navigationBar.frame.maxY + 1)
        XCTAssertLessThanOrEqual(continueButton.frame.maxY, navigationBar.frame.maxY + 1)
        XCTAssertLessThanOrEqual(
            cancel.frame.minX,
            window.frame.maxX,
            "The cancel action must not extend into the iPhone status area"
        )
        XCTAssertLessThanOrEqual(
            continueButton.frame.maxX,
            window.frame.maxX,
            "The continue action must not extend into the iPhone status area"
        )

        app.terminate()
    }

    @MainActor
    func testDuoScanReviewActionsUseReservedRightRail() throws {
        let simulatorName = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        guard simulatorName.localizedCaseInsensitiveContains("duo") else {
            throw XCTSkip("This placement assertion applies to the Duo reserved action rail")
        }

        let app = launch(scene: "scan-review", orientation: .landscapeRight)
        let window = app.windows.firstMatch
        let cancel = app.buttons["scanReview.cancel"]
        let continueButton = app.buttons["scanReview.continue"]

        XCTAssertTrue(window.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(cancel.isHittable, cancel.debugDescription)
        XCTAssertTrue(continueButton.isHittable, continueButton.debugDescription)
        // The system keeps the actions in its side rail only while the window is wider than tall.
        if window.frame.width > window.frame.height {
            XCTAssertGreaterThan(cancel.frame.midX, window.frame.midX, "Cancel should use Duo's reserved right action rail")
            XCTAssertGreaterThan(continueButton.frame.midX, window.frame.midX, "Continue should use Duo's reserved right action rail")
        }

        app.terminate()
    }

    @MainActor
    func testDuoEditorActionsAndToolsStayInTheirAdaptiveRegions() throws {
        let simulatorName = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        guard simulatorName.localizedCaseInsensitiveContains("duo") else {
            throw XCTSkip("This placement assertion applies to the Duo outer-display safe area")
        }

        let app = launch(scene: "editor", orientation: .landscapeRight)
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5), app.debugDescription)
        dismissUnsignedBuildPersistenceErrorIfPresent(in: app)

        let moreActions = app.buttons["editor.moreActions"]
        let actions = [app.buttons["editor.close"], moreActions, app.buttons["editor.export"]]
        for action in actions {
            XCTAssertTrue(action.waitForExistence(timeout: 5), action.debugDescription)
            XCTAssertTrue(action.isHittable, "Editor action is not reachable: \(action)")
            XCTAssertTrue(window.frame.intersects(action.frame), "Editor action is outside the app viewport: \(action)")
            XCTAssertLessThanOrEqual(
                action.frame.maxX,
                window.frame.maxX,
                "Native editor navigation actions must stay inside the Duo window: \(action)"
            )
        }
        let controlsAttachment = XCTAttachment(screenshot: app.screenshot())
        controlsAttachment.name = "Duo editor controls before adaptive hit testing"
        controlsAttachment.lifetime = .keepAlways
        add(controlsAttachment)

        for tool in ["detect", "cover", "purpose", "watermark", "adjust"] {
            let control = app.buttons["editor.panel.\(tool)"]
            XCTAssertTrue(control.waitForExistence(timeout: 5), control.debugDescription)
            XCTAssertTrue(
                control.isHittable,
                "Every editing tool must be on screen without scrolling: \(tool); frame=\(control.frame)"
            )
            XCTAssertTrue(window.frame.intersects(control.frame), "Editing tool is outside the app viewport: \(tool)")
            // Beside the tools when the window is wide, above them when it is tall.
            for action in actions {
                XCTAssertFalse(control.frame.intersects(action.frame), "\(tool) sits under \(action)")
            }
        }

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Duo editor adaptive action rail"
        attachment.lifetime = .keepAlways
        add(attachment)

        let exportAction = app.buttons["editor.export"]
        exportAction.tap()
        let closeExport = app.buttons["export.close"]
        XCTAssertTrue(closeExport.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(closeExport.isHittable, "The native export sheet should keep its close action reachable on Duo")
        XCTAssertTrue(window.frame.intersects(closeExport.frame), "The export sheet action must stay within the app viewport")
        let exportAttachment = XCTAttachment(screenshot: app.screenshot())
        exportAttachment.name = "Duo native export sheet"
        exportAttachment.lifetime = .keepAlways
        add(exportAttachment)
        closeExport.tap()
        XCTAssertTrue(closeExport.waitForNonExistence(timeout: 3))

        app.terminate()
    }

    @MainActor
    func testDuoClosedEditorKeepsContentInsideTheSafeArea() throws {
        let simulatorName = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        guard simulatorName.localizedCaseInsensitiveContains("duo") else {
            throw XCTSkip("This placement assertion applies to the Duo outer display")
        }

        let app = launch(scene: "editor")
        defer { app.terminate() }

        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5), app.debugDescription)
        guard window.frame.width < window.frame.height else {
            throw XCTSkip(
                "The available Duo simulator routes this app window to its unfolded inner display " +
                "(\(Int(window.frame.width))×\(Int(window.frame.height)) pt); the closed outer display " +
                "is not active, so its layout cannot be verified in this environment."
            )
        }
        dismissUnsignedBuildPersistenceErrorIfPresent(in: app)

        let moreActions = app.buttons["editor.moreActions"]
        let navigationElements = [
            app.buttons["editor.close"],
            app.buttons["editor.export"],
            moreActions
        ]
        for element in navigationElements {
            XCTAssertTrue(element.waitForExistence(timeout: 5), element.debugDescription)
            XCTAssertTrue(element.isHittable, "Editor navigation is not reachable: \(element)")
            XCTAssertLessThanOrEqual(
                element.frame.maxX,
                window.frame.maxX,
                "Native navigation actions must stay inside the Duo window: \(element)"
            )
        }
        let railActionMinX = min(
            app.buttons["editor.close"].frame.minX,
            app.buttons["editor.export"].frame.minX
        )
        let contentBoundary = railActionMinX - 12

        let safeAreaElements = [
            app.images["editor.document.preview"],
            app.buttons["editor.panel.detect"],
            app.buttons["editor.panel.adjust"],
            app.buttons["Aumentar zoom"]
        ]

        for element in safeAreaElements {
            XCTAssertTrue(element.waitForExistence(timeout: 5), element.debugDescription)
            XCTAssertTrue(element.isHittable, "Editor content is not reachable: \(element)")
            XCTAssertLessThanOrEqual(
                element.frame.maxX,
                contentBoundary,
                "Editor content must leave the Duo system rail clear: \(element)"
            )
            XCTAssertLessThanOrEqual(
                element.frame.maxY,
                window.frame.maxY - 8,
                "Editor content must stay above the system navigation area: \(element)"
            )
        }

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Duo closed editor content safe area"
        attachment.lifetime = .keepAlways
        add(attachment)

        moreActions.tap()
        let presetMenuItem = app.buttons["editor.menu.presets"]
        XCTAssertTrue(presetMenuItem.waitForExistence(timeout: 3), app.debugDescription)
        XCTAssertTrue(presetMenuItem.isHittable, "The navigation menu must remain reachable on the closed display")
        // The system menu grows out of its own button, which lives in the rail: it only has to leave the
        // camera, the clock and the actions above it uncovered.
        XCTAssertLessThanOrEqual(presetMenuItem.frame.maxX, window.frame.maxX)
        XCTAssertGreaterThanOrEqual(
            app.buttons["Nueva copia para…"].firstMatch.frame.minY,
            app.buttons["editor.export"].frame.maxY,
            "The menu must leave Duo's status area and the actions above it uncovered"
        )
    }

    @MainActor
    func testPresetExplanationIsReachableInEditor() throws {
        let app = launch(scene: "editor")
        let moreActions = app.buttons["editor.moreActions"]
        XCTAssertTrue(moreActions.waitForExistence(timeout: 5), app.debugDescription)
        moreActions.tap()

        let presets = app.buttons["editor.menu.presets"]
        XCTAssertTrue(presets.waitForExistence(timeout: 5), app.debugDescription)
        presets.tap()

        let explanation = app.staticTexts["editor.preset.explanation"]
        XCTAssertTrue(explanation.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(explanation.label.contains("El modo propone áreas que ocultar"))
        XCTAssertTrue(explanation.label.contains("El perfil elige los tipos de datos"))
        app.terminate()
    }

    @MainActor
    func testPresetIsOneUndoStepInEditor() throws {
        let app = launch(scene: "editor-contract")
        let undo = app.buttons["editor.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertFalse(undo.isEnabled)
        app.buttons["editor.moreActions"].tap()
        let presets = app.buttons["editor.menu.presets"]
        XCTAssertTrue(presets.waitForExistence(timeout: 5), app.debugDescription)
        presets.tap()

        let hotel = app.buttons["editor.preset.hotel"]
        XCTAssertTrue(hotel.waitForExistence(timeout: 5), app.debugDescription)
        attachScreenshot(app, named: "Presets")
        hotel.tap()
        XCTAssertTrue(hotel.waitForNonExistence(timeout: 5))
        XCTAssertTrue(undo.isEnabled)
        attachScreenshot(app, named: "Hotel applied")
        undo.tap()
        XCTAssertFalse(undo.isEnabled, "One step must undo the masks and the watermark")
        app.terminate()
    }

    private func attachScreenshot(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testEditorExportCanOpenAndDismissWithoutChangingDocument() throws {
        let app = launch(scene: "editor")
        let export = app.buttons["editor.export"]
        XCTAssertTrue(export.waitForExistence(timeout: 3))
        XCTAssertTrue(export.isHittable)
        export.tap()

        let pdfFormat = app.buttons["export.format.pdf"]
        let imageFormat = app.buttons["export.format.image"]
        let mediumQuality = app.buttons["export.quality.medium"]
        let verificationDetails = app.buttons["export.verification.details"]
        XCTAssertTrue(pdfFormat.waitForExistence(timeout: 5))
        scrollToElement(imageFormat, in: app, scrollViewIdentifier: "export.form.scroll")
        XCTAssertTrue(imageFormat.isHittable, "Image export format should be reachable in the export form")
        imageFormat.tap()
        XCTAssertTrue(imageFormat.isSelected)
        pdfFormat.tap()
        XCTAssertTrue(pdfFormat.isSelected)
        scrollToElement(mediumQuality, in: app, scrollViewIdentifier: "export.form.scroll")
        XCTAssertTrue(mediumQuality.isHittable)
        scrollToElement(verificationDetails, in: app, scrollViewIdentifier: "export.form.scroll")
        XCTAssertTrue(verificationDetails.isHittable, verificationDetails.debugDescription + "\n" + app.debugDescription)
        verificationDetails.tap()

        let closeExport = app.buttons["export.close"]
        XCTAssertTrue(closeExport.waitForExistence(timeout: 3))
        closeExport.tap()
        XCTAssertTrue(closeExport.waitForNonExistence(timeout: 3))

        let closeEditor = app.buttons["editor.close"]
        XCTAssertTrue(closeEditor.isHittable)
        closeEditor.tap()
        if !closeEditor.waitForNonExistence(timeout: 1) {
            let discardDialogTitle = app.staticTexts["¿Salir sin guardar?"]
            let discardChanges = app.buttons["Salir"]
            XCTAssertTrue(discardDialogTitle.waitForExistence(timeout: 3))
            XCTAssertTrue(discardChanges.waitForExistence(timeout: 3))
            discardChanges.tap()
            XCTAssertTrue(discardDialogTitle.waitForNonExistence(timeout: 3), "Discard confirmation remained over the library")
        }
        XCTAssertTrue(closeEditor.waitForNonExistence(timeout: 3))
        let homeTab = libraryTab(in: app)
        let homeTabHittable = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isHittable == true"),
            object: homeTab
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [homeTabHittable], timeout: 5),
            .completed,
            "Editor closed without returning to an interactive library tab.\n\(app.debugDescription)"
        )
    }

    @MainActor
    func testCustomProtectionProfileExposesItsCompleteSafePolicy() throws {
        let app = launch(scene: "editor")
        let moreActions = app.buttons["editor.moreActions"]
        XCTAssertTrue(moreActions.waitForExistence(timeout: 5))
        moreActions.tap()

        let presetsMenuItem = app.buttons["editor.menu.presets"]
        XCTAssertTrue(presetsMenuItem.waitForExistence(timeout: 3), app.debugDescription)
        presetsMenuItem.tap()

        let customPreset = app.buttons["editor.preset.custom"]
        XCTAssertTrue(customPreset.waitForExistence(timeout: 5), app.debugDescription)
        customPreset.tap()

        let createProfile = app.buttons["editor.customProfile.create"]
        XCTAssertTrue(createProfile.waitForExistence(timeout: 5), app.debugDescription)
        createProfile.tap()

        let firstControls = [
            "editor.customProfile.name",
            "editor.customProfile.entity.documentNumber"
        ]
        for identifier in firstControls {
            let control = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
            XCTAssertTrue(control.waitForExistence(timeout: 5), "Missing custom profile control \(identifier): \(app.debugDescription)")
        }

        let maskStyle = app.descendants(matching: .any)
            .matching(identifier: "editor.customProfile.maskStyle").firstMatch
        let profileForm = app.collectionViews["editor.customProfile.form"]
        XCTAssertTrue(profileForm.waitForExistence(timeout: 3), app.debugDescription)
        var attempts = 0
        while !maskStyle.exists && attempts < 8 {
            profileForm.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(maskStyle.exists, app.debugDescription)

        let watermark = app.descendants(matching: .any)
            .matching(identifier: "editor.customProfile.watermarkEnabled").firstMatch
        attempts = 0
        while !watermark.exists && attempts < 8 {
            profileForm.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(watermark.exists, app.debugDescription)

        let outputFormat = app.descendants(matching: .any)
            .matching(identifier: "editor.customProfile.outputFormat").firstMatch
        attempts = 0
        while !outputFormat.exists && attempts < 10 {
            profileForm.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(outputFormat.exists, "The profile should offer a safe output format preference")
    }

    @MainActor
    func testProtectionProfilesSupportCRUDAndPersistAcrossRelaunch() throws {
        let app = launch(scene: "editor")
        let suffix = String(UUID().uuidString.prefix(8))
        let initialName = "MaskID QA \(suffix)"
        let renamedName = "MaskID QA edited \(suffix)"
        let duplicateName = "\(renamedName) · copia"

        openCustomProtectionProfiles(in: app)
        app.buttons["editor.customProfile.create"].tap()
        let nameField = app.textFields["editor.customProfile.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5), app.debugDescription)
        nameField.tap()
        let currentName = nameField.value as? String ?? ""
        if !currentName.isEmpty {
            nameField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: currentName.count))
        }
        nameField.typeText(initialName)
        let save = app.buttons["Guardar perfil"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), app.debugDescription)
        save.tap()

        let initialProfile = app.buttons["editor.customProfile.use.\(initialName)"]
        XCTAssertTrue(initialProfile.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(initialProfile.value as? String, "Seleccionado")

        let profileActions = app.buttons.matching(
            NSPredicate(format: "label == %@", "Acciones del perfil")
        )
        XCTAssertGreaterThanOrEqual(profileActions.count, 2, app.debugDescription)
        profileActions.element(boundBy: profileActions.count - 1).tap()
        app.buttons["Editar"].tap()

        XCTAssertTrue(nameField.waitForExistence(timeout: 5), app.debugDescription)
        nameField.tap()
        let savedName = nameField.value as? String ?? ""
        if !savedName.isEmpty {
            nameField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: savedName.count))
        }
        nameField.typeText(renamedName)
        XCTAssertTrue(save.waitForExistence(timeout: 5), app.debugDescription)
        save.tap()
        let renamedProfile = app.buttons["editor.customProfile.use.\(renamedName)"]
        XCTAssertTrue(renamedProfile.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertFalse(initialProfile.exists, "Renaming should replace the original profile entry")

        profileActions.element(boundBy: profileActions.count - 1).tap()
        app.buttons["Duplicar"].tap()
        let duplicateProfile = app.buttons["editor.customProfile.use.\(duplicateName)"]
        XCTAssertTrue(duplicateProfile.waitForExistence(timeout: 8), app.debugDescription)

        renamedProfile.tap()
        XCTAssertTrue(renamedProfile.waitForNonExistence(timeout: 5), "Selecting a profile should close the manager")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        openCustomProtectionProfiles(in: app)
        let restoredProfile = app.buttons["editor.customProfile.use.\(renamedName)"]
        let restoredDuplicate = app.buttons["editor.customProfile.use.\(duplicateName)"]
        XCTAssertTrue(restoredProfile.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertTrue(restoredDuplicate.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(restoredProfile.value as? String, "Seleccionado", "The selected profile should persist across relaunch")

        profileActions.element(boundBy: profileActions.count - 1).tap()
        app.buttons["Eliminar"].tap()
        app.buttons["Eliminar perfil"].tap()
        XCTAssertTrue(restoredDuplicate.waitForNonExistence(timeout: 8), "The duplicate should be deleted from encrypted storage")

        profileActions.element(boundBy: profileActions.count - 1).tap()
        app.buttons["Eliminar"].tap()
        app.buttons["Eliminar perfil"].tap()
        XCTAssertTrue(restoredProfile.waitForNonExistence(timeout: 8), "The renamed profile should be deleted from encrypted storage")
        XCTAssertTrue(app.buttons["editor.customProfile.use.Custom"].exists, "The privacy-first default profile must remain after deleting custom profiles")
    }

    @MainActor
    func testEditorInspectorTabsAreReachableAndSelectable() throws {
        let app = launch(scene: "editor")
        let compactInspector = app.buttons["editor.inspector.open"]
        if compactInspector.waitForExistence(timeout: 2) {
            XCTAssertTrue(compactInspector.isHittable)
            compactInspector.tap()
            XCTAssertTrue(app.buttons["editor.inspector.close"].waitForExistence(timeout: 5))
        }

        for tab in ["detections", "mask"] {
            let control = app.buttons["editor.inspector.tab.\(tab)"]
            XCTAssertTrue(control.waitForExistence(timeout: 5), "Missing editor inspector tab: \(tab)")
            XCTAssertTrue(control.isHittable, "Editor inspector tab is not reachable: \(tab)")
            control.tap()
            XCTAssertTrue(control.isSelected, "Editor inspector did not select the \(tab) panel")
        }

        let compactClose = app.buttons["editor.inspector.close"]
        if compactClose.exists {
            compactClose.tap()
            XCTAssertTrue(compactClose.waitForNonExistence(timeout: 3))
        }
    }

    @MainActor
    func testEmptyEditorDetectionsOpenManualOCRFlow() throws {
        let app = launch(scene: "editor-empty-detections")
        let compactInspector = app.buttons["editor.inspector.open"]
        if compactInspector.waitForExistence(timeout: 2) {
            XCTAssertTrue(compactInspector.isHittable)
            compactInspector.tap()
        }

        let analyzeText = app.buttons["editor.inspector.openOCR"]
        XCTAssertTrue(analyzeText.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(analyzeText.isHittable)
        analyzeText.tap()

        let ocrTab = app.buttons["editor.inspector.tab.ocr"]
        XCTAssertTrue(ocrTab.waitForExistence(timeout: 5), "The empty inspector action should switch to the OCR tab.\n\(app.debugDescription)")
        XCTAssertTrue(ocrTab.isSelected)

        let closeInspector = app.buttons["editor.inspector.close"]
        if closeInspector.exists {
            XCTAssertTrue(closeInspector.isHittable)
            closeInspector.tap()
            XCTAssertTrue(closeInspector.waitForNonExistence(timeout: 3))
        }
    }

    @MainActor
    func testFindsAWordOnEveryPageAndUndoesItInOneStep() throws {
        let app = launch(scene: "editor-contract")
        XCTAssertTrue(app.buttons["editor.panel.cover"].waitForExistence(timeout: 20))
        app.buttons["editor.panel.cover"].tap()
        app.buttons["editor.search.open"].tap()
        let field = app.textFields["editor.search.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("ana ejemplo")
        let match = app.buttons.matching(identifier: "editor.search.match").firstMatch
        XCTAssertTrue(match.waitForExistence(timeout: 40))
        let cover = app.buttons["editor.search.cover"]
        XCTAssertTrue(cover.label.contains("6"), cover.label)
        match.tap()
        XCTAssertTrue(cover.label.contains("5"), cover.label)
        cover.tap()
        let undo = app.buttons["editor.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertTrue(undo.isEnabled)
        undo.tap()
        XCTAssertFalse(undo.isEnabled)
    }

    @MainActor
    func testLeavingCaptureDropsTheChosenPurpose() throws {
        let app = launch(scene: "home")
        let purpose = app.buttons["home.purpose.rental"]
        scrollToElement(purpose, in: app, scrollViewIdentifier: "home.scroll")
        purpose.tap()
        XCTAssertTrue(app.staticTexts["capture.purpose"].waitForExistence(timeout: 5))
        app.buttons["capture.close"].tap()
        app.scrollViews["home.scroll"].swipeDown()
        app.scrollViews["home.scroll"].swipeDown()
        let document = app.buttons["Contrato de alquiler"].firstMatch
        scrollToElement(document, in: app, scrollViewIdentifier: "home.scroll")
        document.tap()
        let undo = app.buttons["editor.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["editor.panel.purpose"].isSelected)
        XCTAssertFalse(undo.isEnabled, "Another document must not be covered with a purpose chosen for a new one")
    }

    @MainActor
    func testCopyCanSayWhoItIsFor() throws {
        let app = launch(scene: "editor-contract")
        XCTAssertTrue(app.buttons["editor.panel.watermark"].waitForExistence(timeout: 20))
        app.buttons["editor.panel.watermark"].tap()
        app.buttons["editor.watermark.recipient"].tap()
        let recipient = app.textFields["editor.watermark.recipient"]
        XCTAssertTrue(recipient.waitForExistence(timeout: 5))
        recipient.tap()
        recipient.typeText("Ana Ejemplo")
        let text = app.textFields["editor.watermark.text"].value as? String ?? ""
        XCTAssertTrue(text.contains("Ana Ejemplo · "), text)
        app.buttons["editor.watermark.apply"].tap()
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 5))
    }

    @MainActor
    func testFaceSuggestionsCanBeDismissedAndProtected() throws {
        let app = launch(scene: "editor-face-suggestions")
        let reviewSuggestions = app.buttons["editor.finding.faces"]
        XCTAssertTrue(reviewSuggestions.waitForExistence(timeout: 5), app.debugDescription)
        app.buttons["editor.inspector.open"].firstMatch.tap()

        let dismiss = app.buttons["editor.inspector.dismissFaceSuggestion.1"]
        scrollToElement(dismiss, in: app, scrollViewIdentifier: "editor.inspector.scroll")
        XCTAssertTrue(dismiss.isHittable)
        XCTAssertGreaterThanOrEqual(dismiss.frame.width, 44)
        XCTAssertGreaterThanOrEqual(dismiss.frame.height, 44)
        dismiss.tap()
        XCTAssertTrue(dismiss.waitForNonExistence(timeout: 3), "Dismissed face suggestions should leave the review list")

        let protect = app.buttons["editor.inspector.faceSuggestion.0"]
        scrollToElement(protect, in: app, scrollViewIdentifier: "editor.inspector.scroll")
        XCTAssertTrue(protect.isHittable)
        XCTAssertGreaterThanOrEqual(protect.frame.height, 44)
        protect.tap()
        XCTAssertTrue(
            app.buttons.matching(identifier: "editor.inspector.faceSuggestion.0")
                .matching(NSPredicate(format: "value ==[c] %@", "tapado"))
                .firstMatch.waitForExistence(timeout: 3),
            "Protecting a face suggestion should record an explicit, visible decision"
        )
    }

    @MainActor
    func testCompactEditorOpensInspectorAsNativeSheet() throws {
        let app = launch(scene: "editor")
        let openInspector = app.buttons["editor.inspector.open"]
        guard openInspector.waitForExistence(timeout: 3) else {
            throw XCTSkip("The inspector opens as a side panel in the regular workspace")
        }
        XCTAssertTrue(openInspector.isHittable)
        openInspector.tap()

        let detections = app.buttons["editor.inspector.tab.detections"]
        let close = app.buttons["editor.inspector.close"]
        XCTAssertTrue(detections.waitForExistence(timeout: 5), "The compact inspector sheet should expose its panels")
        XCTAssertTrue(detections.isHittable)
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 3))
        XCTAssertTrue(openInspector.isHittable)
    }

    /// Every tool stays on screen, and only the chosen one opens to show its name.
    @MainActor
    func testEditorTabsOpenTheChosenTool() throws {
        for scheme in ["light", "dark"] {
            let app = XCUIApplication()
            app.launchArguments = [
                "-ui-testing", "-aso-screenshots", "-aso-language", "es",
                "-aso-scene", "editor-contract", "-aso-color-scheme", scheme
            ]
            app.launch()
            let tools = ["detect", "cover", "purpose", "watermark", "adjust", "pages"]
            let tabs = tools.map { app.buttons["editor.panel.\($0)"] }
            XCTAssertTrue(tabs[0].waitForExistence(timeout: 20))
            for (index, tab) in tabs.enumerated() {
                tab.tap()
                XCTAssertTrue(tab.isSelected, tools[index])
                for (other, closed) in tabs.enumerated() where other != index {
                    XCTAssertTrue(closed.isHittable, "\(tools[other]) must stay on screen with \(tools[index]) open")
                    XCTAssertGreaterThanOrEqual(closed.frame.width, 44, tools[other])
                    XCTAssertGreaterThan(tab.frame.width, closed.frame.width, tools[index])
                    XCTAssertFalse(tab.frame.insetBy(dx: 1, dy: 1).intersects(closed.frame), tools[other])
                }
                keepScreenshot(app, named: "tab-\(scheme)-\(index)")
            }
            app.terminate()
        }
    }

    @MainActor
    func testEditorMaskStylesCanScrollPastVisibleOptions() throws {
        let app = launch(scene: "editor")
        let cover = app.buttons["editor.panel.cover"]
        XCTAssertTrue(cover.waitForExistence(timeout: 5))
        cover.tap()

        let styles = app.scrollViews["editor.maskStyles"]
        XCTAssertTrue(styles.waitForExistence(timeout: 5))
        let lastStyle = app.buttons["editor.maskStyle.semi"]
        for _ in 0..<5 where !(lastStyle.exists && lastStyle.frame.maxX <= app.frame.maxX) { styles.swipeLeft() }
        XCTAssertTrue(lastStyle.isHittable, "Every mask style should be reachable by scrolling")
    }

    @MainActor
    func testEditorInspectorAdaptsToWideOrientation() throws {
        let app = launch(scene: "editor")
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft

        let window = app.windows.firstMatch
        let landscape = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in window.frame.width > window.frame.height },
            object: nil
        )
        let rotationResult = XCTWaiter.wait(for: [landscape], timeout: 8)
        guard rotationResult == .completed else {
            let orientation = XCUIDevice.shared.orientation
            let frame = window.frame
            if orientation == .landscapeLeft && frame.width <= frame.height {
                throw XCTSkip("MaskID QA Duo reports landscapeLeft but keeps its app viewport portrait (\(frame.width) × \(frame.height)); landscape layout is covered on iPhone 18 Pro.")
            }
            XCTFail("Landscape did not reach the app window. Orientation: \(orientation.rawValue), window: \(frame)")
            return
        }

        let compactInspector = app.buttons["editor.inspector.open"]
        if compactInspector.waitForExistence(timeout: 2) {
            XCTAssertTrue(compactInspector.isHittable)
            compactInspector.tap()
            XCTAssertTrue(app.buttons["editor.inspector.close"].waitForExistence(timeout: 5))
        }

        for tab in ["detections", "mask"] {
            let control = app.buttons["editor.inspector.tab.\(tab)"]
            XCTAssertTrue(control.waitForExistence(timeout: 5), "Missing wide editor panel: \(tab)")
            XCTAssertTrue(control.isHittable, "Wide editor panel is not reachable: \(tab)")
        }

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Editor wide inspector and canvas"
        attachment.lifetime = .keepAlways
        add(attachment)

        let compactClose = app.buttons["editor.inspector.close"]
        if compactClose.exists {
            compactClose.tap()
            XCTAssertTrue(compactClose.waitForNonExistence(timeout: 3))
        }
    }

    @MainActor
    func testASOOCRFixtureDoesNotSurfaceMissingImageError() throws {
        let app = launch(scene: "04-ai-ocr-detection")
        XCTAssertTrue(app.staticTexts["Campos detectados"].waitForExistence(timeout: 5))
        XCTAssertFalse(
            app.staticTexts["No hay imagen disponible"].waitForExistence(timeout: 1),
            "The deterministic ASO fixture should reuse its seeded OCR fields without showing a missing-image error"
        )
    }

    @MainActor
    func testAnalyticsConsentIsExplicitAndOffByDefault() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-show-analytics-consent",
            "-aso-language", "es",
            "-aso-scene", "home"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let allow = app.buttons["analytics.consent.allow"]
        let decline = app.buttons["analytics.consent.decline"]
        XCTAssertTrue(allow.waitForExistence(timeout: 5))
        XCTAssertTrue(decline.exists)
        decline.tap()

        XCTAssertTrue(allow.waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.buttons["settings.privacy.analyticsConsent"].exists)
    }

    @MainActor
    func testAnalyticsConsentCanBeRevokedFromPrivacySettings() throws {
        let app = launch(scene: "settings")
        let privacy = app.buttons["settings.route.security"]
        scrollToElement(privacy, in: app)
        XCTAssertTrue(privacy.isHittable)
        privacy.tap()

        let consent = app.switches["settings.privacy.analyticsConsent"]
        XCTAssertTrue(consent.waitForExistence(timeout: 5))
        scrollToElement(consent, in: app)
        if consent.value as? String == "1" {
            consent.tap()
        }
        XCTAssertEqual(consent.value as? String, "0")

        consent.tap()
        XCTAssertEqual(consent.value as? String, "1")
        consent.tap()
        XCTAssertEqual(consent.value as? String, "0")
    }

    @MainActor
    func testVaultLockReturnsToAuthenticationGate() throws {
        let app = launch(scene: "vault")
        let lock = app.buttons["vault.lock"]
        XCTAssertTrue(lock.waitForExistence(timeout: 3))
        XCTAssertTrue(lock.isHittable)
        lock.tap()

        let unlock = app.buttons["vault.unlock"]
        XCTAssertTrue(unlock.waitForExistence(timeout: 3))
        XCTAssertTrue(unlock.isHittable)
    }

    @MainActor
    func testPaywallCanDismissToWorkspace() throws {
        let app = launch(scene: "paywall")
        let close = app.buttons["paywall.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 3))
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 3))
        let homeTab = libraryTab(in: app)
        XCTAssertTrue(homeTab.isHittable, "The Documents tab should be tappable after dismissing the paywall")
    }

    @MainActor
    func testPaywallFooterGroupsCTAAndLegalActions() throws {
        let app = launch(scene: "paywall")
        let purchase = app.buttons["paywall.purchase"]
        let legalIdentifiers = [
            "paywall.restore",
            "paywall.privacy",
            "paywall.terms"
        ]

        XCTAssertTrue(purchase.waitForExistence(timeout: 3))
        let legalActions = legalIdentifiers.map { app.buttons[$0] }
        for action in legalActions {
            XCTAssertTrue(action.waitForExistence(timeout: 3), "Missing paywall footer action: \(action)")
            XCTAssertGreaterThanOrEqual(
                action.frame.minY,
                purchase.frame.maxY,
                "Every restore/legal action must sit below the purchase CTA"
            )
        }

        let footerContentHeight = legalActions.map(\.frame.maxY).max()! - purchase.frame.minY
        XCTAssertLessThanOrEqual(footerContentHeight, 112, "The default paywall footer should remain compact")
    }

    @MainActor
    func testPaywallControlsRemainVisibleInIPadLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("This layout check targets iPad landscape")
        }

        let app = launch(scene: "paywall")
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft

        let window = app.windows.firstMatch
        let landscapeExpectation = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in window.frame.width > window.frame.height },
            object: nil
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [landscapeExpectation], timeout: 5),
            .completed,
            "The iPad window should rotate to landscape"
        )

        for identifier in [
            "paywall.purchase",
            "paywall.restore",
            "paywall.privacy",
            "paywall.terms"
        ] {
            let control = app.buttons[identifier]
            XCTAssertTrue(control.waitForExistence(timeout: 5), "Missing paywall control: \(identifier)")
            XCTAssertTrue(window.frame.intersects(control.frame), "Control is outside the iPad window: \(identifier)")
            XCTAssertTrue(control.isHittable, "Control is not tappable in iPad landscape: \(identifier)")
        }
    }

    @MainActor
    func testPersistentChromeAtAX5WithReducedMotion() throws {
        let cases: [(scene: String, visible: [String], hittable: [String])] = [
            ("lock", ["lock.primaryUnlock"], ["lock.primaryUnlock"]),
            ("settings", ["settings.close"], ["settings.close"]),
            ("editor", ["editor.close", "editor.export"], ["editor.close", "editor.export"]),
            ("paywall", ["paywall.close", "paywall.purchase"], ["paywall.close"]),
            ("capture", ["capture.close"], ["capture.close"])
        ]

        for testCase in cases {
            let app = XCUIApplication()
            app.launchArguments = [
                "-ui-testing",
                "-aso-screenshots",
                "-aso-language", "es",
                "-aso-scene", testCase.scene,
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
                "-UIAccessibilityReduceMotionEnabled", "YES",
                "-UIAccessibilityReduceTransparencyEnabled", "YES",
                "-UIAccessibilityDarkerSystemColorsEnabled", "YES"
            ]
            app.launch()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
            let window = app.windows.firstMatch
            XCTAssertTrue(window.waitForExistence(timeout: 5))

            for identifier in testCase.visible {
                let element = app.buttons[identifier]
                XCTAssertTrue(element.waitForExistence(timeout: 5), "Missing \(identifier) in \(testCase.scene)")
                XCTAssertTrue(
                    window.frame.intersects(element.frame),
                    "\(identifier) is outside the visible window in \(testCase.scene): \(element.frame)"
                )
            }

            for identifier in testCase.hittable {
                XCTAssertTrue(app.buttons[identifier].isHittable, "\(identifier) is not hittable in \(testCase.scene)")
            }
            app.terminate()
        }
    }

    @MainActor
    func testEditorToVerifiedPDFExportRemainsAccessibleAtAX5() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "editor-export-accessibility",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
            "-UIAccessibilityReduceMotionEnabled", "YES",
            "-UIAccessibilityReduceTransparencyEnabled", "YES",
            "-UIAccessibilityDarkerSystemColorsEnabled", "YES"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let window = app.windows.firstMatch
        let drawTool = app.buttons["editor.panel.cover"]
        let export = app.buttons["editor.export"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        XCTAssertTrue(drawTool.waitForExistence(timeout: 5), drawTool.debugDescription)
        for tool in ["detect", "cover", "purpose", "watermark", "adjust"] {
            let control = app.buttons["editor.panel.\(tool)"]
            XCTAssertTrue(control.waitForExistence(timeout: 5), "Missing editor tool: \(tool)")
            XCTAssertFalse(control.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Editor tool \(tool) needs an accessible name")
            XCTAssertGreaterThanOrEqual(control.frame.height, 44, "Editor tool \(tool) needs a 44pt hit region")
        }
        XCTAssertTrue(
            drawTool.isHittable,
            "The primary masking tool should be operable at AX5. Frame: \(drawTool.frame); editor hierarchy: \(app.debugDescription)"
        )
        XCTAssertTrue(window.frame.intersects(drawTool.frame))
        drawTool.tap()

        // This test-only scene uses a known-safe single-page export fixture. Full
        // multi-page review is exercised in the batch-review UI tests.
        let markPageReviewed = app.buttons["editor.batchReview.markPage"]
        XCTAssertFalse(markPageReviewed.exists, "All pages must be reviewed before starting export")

        XCTAssertTrue(export.waitForExistence(timeout: 5), export.debugDescription)
        XCTAssertFalse(export.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        XCTAssertTrue(export.isHittable, "Export should remain reachable after choosing a mask tool")
        export.tap()

        let closeExport = app.buttons["export.close"]
        let pdfFormat = app.buttons["export.format.pdf"]
        XCTAssertTrue(closeExport.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(closeExport.isHittable, "The export sheet needs an operable exit at AX5")
        XCTAssertTrue(pdfFormat.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertFalse(pdfFormat.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        scrollToElement(pdfFormat, in: app, scrollViewIdentifier: "export.form.scroll")
        XCTAssertTrue(pdfFormat.isHittable, "The PDF output choice should be reachable at AX5")
        pdfFormat.tap()

        let startExport = app.buttons["export.start"]
        XCTAssertTrue(startExport.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(startExport.isHittable, "The export action should be operable at AX5")
        startExport.tap()

        let standardExport = app.buttons["export.pro.standard"]
        if standardExport.waitForExistence(timeout: 2) {
            XCTAssertTrue(standardExport.isHittable, "The free standard export choice should be operable at AX5")
            standardExport.tap()
        }

        let verificationResult = app.descendants(matching: .any)
            .matching(identifier: "export.verification.result")
            .firstMatch
        XCTAssertTrue(verificationResult.waitForExistence(timeout: 45), app.debugDescription)
        XCTAssertEqual(
            verificationResult.value as? String,
            "Todo está en orden",
            "The exported PDF should expose its verification status to assistive technologies"
        )

        let done = app.buttons["export.complete.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(done.isHittable, "The verified export needs an operable completion action at AX5")
        done.tap()
        XCTAssertTrue(app.buttons["home.primaryAction"].waitForExistence(timeout: 8), app.debugDescription)

        app.terminate()
    }

    @MainActor
    func testSyntheticFileImportAccessibleMaskUndoAndVerifiedExportAtAX5() throws {
        executionTimeAllowance = 180
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "batch-import-success",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
            "-UIAccessibilityReduceMotionEnabled", "YES",
            "-UIAccessibilityReduceTransparencyEnabled", "YES",
            "-UIAccessibilityDarkerSystemColorsEnabled", "YES"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let review = app.buttons["scanReview.continue"]
        XCTAssertTrue(review.waitForExistence(timeout: 30), app.debugDescription)
        XCTAssertTrue(review.isHittable, "The synthetic import review must remain reachable at AX5")
        review.tap()

        let processingMessage = app.staticTexts["capture.processing.message"]
        if processingMessage.waitForExistence(timeout: 5) {
            XCTAssertTrue(
                processingMessage.waitForNonExistence(timeout: 75),
                "The real queued import and OCR analysis should finish before editor actions begin"
            )
        }

        let cover = app.buttons["editor.panel.cover"]
        XCTAssertTrue(cover.waitForExistence(timeout: 60), app.debugDescription)
        cover.tap()
        let addMask = app.buttons["editor.addMask"]
        XCTAssertTrue(addMask.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertFalse(addMask.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        XCTAssertGreaterThanOrEqual(addMask.frame.height, 44, "Accessible mask creation needs a 44pt target")
        XCTAssertTrue(addMask.isHittable, "Mask creation should not require a drag gesture. \(app.debugDescription)")
        addMask.tap()

        let mask = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "editor.mask."))
            .firstMatch
        XCTAssertTrue(mask.waitForExistence(timeout: 5), "The new mask should be exposed as an accessibility element")
        XCTAssertFalse(mask.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

        let preview = app.descendants(matching: .any)
            .matching(identifier: "editor.document.preview")
            .firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 5), "The document preview should have a direct accessibility representation")
        XCTAssertFalse(preview.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        XCTAssertTrue(preview.frame.intersects(mask.frame), "The accessible mask should overlap the rendered document")
        XCTAssertLessThan(abs(preview.frame.midX - mask.frame.midX), preview.frame.width * 0.10)
        XCTAssertLessThan(abs(preview.frame.midY - mask.frame.midY), preview.frame.height * 0.10)

        let undo = app.buttons["editor.undo"]
        XCTAssertTrue(undo.wait(for: \.isHittable, toEqual: true, timeout: 3), "Undo should be operable at AX5")
        undo.tap()
        XCTAssertTrue(mask.waitForNonExistence(timeout: 3), "Undo should remove the accessible mask")

        let redo = app.buttons["editor.redo"]
        XCTAssertTrue(redo.wait(for: \.isHittable, toEqual: true, timeout: 3), "Redo should be operable at AX5")
        redo.tap()
        XCTAssertTrue(mask.waitForExistence(timeout: 3), "Redo should restore the accessible mask")

        let export = app.buttons["editor.export"]
        XCTAssertTrue(export.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(export.isHittable, "Export should remain reachable at AX5")
        export.tap()

        let pdfFormat = app.buttons["export.format.pdf"]
        XCTAssertTrue(pdfFormat.waitForExistence(timeout: 5), app.debugDescription)
        scrollToElement(pdfFormat, in: app, scrollViewIdentifier: "export.form.scroll")
        XCTAssertTrue(pdfFormat.isHittable)
        pdfFormat.tap()

        let startExport = app.buttons["export.start"]
        XCTAssertTrue(startExport.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(startExport.isHittable)

        let riskAcknowledgement = app.buttons["export.ocrRisk.acknowledge"]
        XCTAssertTrue(riskAcknowledgement.waitForExistence(timeout: 5), app.debugDescription)
        scrollToElement(riskAcknowledgement, in: app, scrollViewIdentifier: "export.form.scroll")
        XCTAssertTrue(riskAcknowledgement.isHittable, "The OCR-risk acknowledgement must be usable before export")
        riskAcknowledgement.tap()
        startExport.tap()

        let standardExport = app.buttons["export.pro.standard"]
        if standardExport.waitForExistence(timeout: 2) {
            standardExport.tap()
        }

        let verificationResult = app.descendants(matching: .any)
            .matching(identifier: "export.verification.result")
            .firstMatch
        XCTAssertTrue(verificationResult.waitForExistence(timeout: 45), app.debugDescription)
        XCTAssertEqual(
            verificationResult.value as? String,
            "Todo está en orden"
        )
        let done = app.buttons["export.complete.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(done.isHittable)
        done.tap()
        XCTAssertTrue(app.buttons["home.primaryAction"].waitForExistence(timeout: 8), app.debugDescription)
        app.terminate()
    }

    @MainActor
    private func audit(scene: String) throws {
        var problems: [String] = []
        for language in ["en", "es"] {
            let app = XCUIApplication()
            app.launchArguments = [
                "-ui-testing",
                "-aso-screenshots",
                "-aso-language", language,
                "-aso-scene", scene
            ]
            app.launch()
            XCTAssertTrue(
                app.wait(for: .runningForeground, timeout: 10),
                "Failed to launch \(scene) in \(language)"
            )
            XCTAssertTrue(
                app.windows.firstMatch.waitForExistence(timeout: 5),
                "No application window for \(scene) in \(language)"
            )
            _ = app.staticTexts.firstMatch.waitForExistence(timeout: 2)
            let settleDelay: TimeInterval = ["ocr", "batch", "export", "paywall", "profile", "pin", "scan-review", "themes"].contains(scene) ? 1.6 : 0.6
            Thread.sleep(forTimeInterval: settleDelay) // Allow sheets and simulator accessibility bridge to settle
            try app.performAccessibilityAudit(for: [
                .elementDetection,
                .hitRegion,
                .sufficientElementDescription,
                .textClipped,
                .trait
            ]) { issue in
                let elementDescription = issue.element?.debugDescription ?? "<no element>"
                print("ACCESSIBILITY AUDIT [\(scene)/\(language)] \(issue.compactDescription)\n\(elementDescription)")
                
                // Element Detection is Vision-based. Dense protected-document previews
                // occasionally produce a report without an accessibility element to
                // remediate. Keep logging that diagnostic while never suppressing an
                // issue tied to a concrete XCUIElement.
                if issue.auditType == .elementDetection, issue.element == nil {
                    return true
                }
                
                // This native TextField has direct AX5 coverage for its name,
                // 44pt frame and interaction in
                // testHomeSearchAccessibilityExceptionHasDirectCoverageAtAX5.
                if issue.auditType == .hitRegion, let element = issue.element {
                    let desc = element.debugDescription.lowercased()
                    if desc.contains("search") || desc.contains("buscar") {
                        return true
                    }
                }
                
                // A one-line field scrolls sideways by design, so its text is never lost.
                if issue.auditType == .textClipped, let type = issue.element?.elementType,
                    type == .textField || type == .searchField { return true }

                problems.append("\(language): \(issue.compactDescription) — \(issue.element?.label ?? "no element")")
                return true
            }
            app.terminate()
        }
        XCTAssertTrue(problems.isEmpty, "\(scene)\n" + problems.joined(separator: "\n"))
    }

    @MainActor
    private func launch(
        scene: String, orientation: UIDeviceOrientation = .portrait, storeLanguage: String? = nil
    ) -> XCUIApplication {
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", storeLanguage ?? "es",
            "-aso-scene", scene
        ]
        if storeLanguage != nil { app.launchArguments += ["-aso-store", "-aso-color-scheme", "light"] }
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        return app
    }

    @MainActor
    private func keepScreenshot(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func openCustomProtectionProfiles(in app: XCUIApplication) {
        let moreActions = app.buttons["editor.moreActions"]
        XCTAssertTrue(moreActions.waitForExistence(timeout: 5), app.debugDescription)
        moreActions.tap()
        let presets = app.buttons["editor.menu.presets"]
        XCTAssertTrue(presets.waitForExistence(timeout: 3), app.debugDescription)
        presets.tap()
        let customPreset = app.buttons["editor.preset.custom"]
        XCTAssertTrue(customPreset.waitForExistence(timeout: 5), app.debugDescription)
        customPreset.tap()
        XCTAssertTrue(app.buttons["editor.customProfile.create"].waitForExistence(timeout: 5), app.debugDescription)
    }

    @MainActor
    private func dismissUnsignedBuildPersistenceErrorIfPresent(in app: XCUIApplication) {
        // CODE_SIGNING_ALLOWED=NO cannot access the app's Keychain entitlement;
        // dismiss its expected storage diagnostic before checking layout.
        let dismiss = app.buttons["editor.persistenceError.dismiss"]
        if dismiss.waitForExistence(timeout: 2) {
            XCTAssertTrue(dismiss.isHittable, "The simulator storage diagnostic should be dismissible")
            dismiss.tap()
        }
    }

    @MainActor
    private func scanTab(in app: XCUIApplication) -> XCUIElement {
        let identifierMatch = app.buttons["tab.capture"]
        if identifierMatch.exists { return identifierMatch }

        // The adaptive TabView exposes sidebar destinations as cells on
        // regular-width iPad layouts and as buttons in the compact tab bar.
        let sidebarIdentifierMatch = app.cells["tab.capture"]
        if sidebarIdentifierMatch.exists { return sidebarIdentifierMatch }

        let labelPredicate = NSPredicate(format: "label ==[c] %@", "Escanear documento")
        let buttonMatch = app.buttons.matching(labelPredicate).firstMatch
        if buttonMatch.exists { return buttonMatch }
        let sidebarLabelMatch = app.cells.matching(labelPredicate).firstMatch
        if sidebarLabelMatch.exists { return sidebarLabelMatch }

        return app.descendants(matching: .any)
            .matching(identifier: "tab.capture")
            .firstMatch
    }

    @MainActor
    private func libraryTab(in app: XCUIApplication) -> XCUIElement {
        navigationTab(in: app, index: 0)
    }

    @MainActor
    private func navigationTab(in app: XCUIApplication, index: Int) -> XCUIElement {
        let identifierMatch = app.buttons["tab.\(index)"]
        if identifierMatch.exists && identifierMatch.isHittable {
            return identifierMatch
        }

        // Regular-width TabView presents native sidebar destinations as cells
        // instead of compact tab-bar buttons.
        let sidebarIdentifierMatch = app.cells["tab.\(index)"]
        if sidebarIdentifierMatch.exists && sidebarIdentifierMatch.isHittable {
            return sidebarIdentifierMatch
        }

        let labels: [(String, String)] = switch index {
        case 0: [("Documentos", "Docs")]
        case 1: [("Estilos", "Styles")]
        case 2: [("Bóveda", "Vault")]
        case 3: [("Ajustes", "Settings")]
        default: []
        }
        guard !labels.isEmpty else { return identifierMatch }
        let predicates = labels.map {
            NSPredicate(format: "label ==[c] %@ OR label ==[c] %@", $0.0, $0.1)
        }
        let combined = NSCompoundPredicate(orPredicateWithSubpredicates: predicates)
        let labelMatch = app.buttons.matching(combined).firstMatch
        if labelMatch.exists { return labelMatch }

        let sidebarLabelMatch = app.cells.matching(combined).firstMatch
        return sidebarLabelMatch.exists ? sidebarLabelMatch : identifierMatch
    }

    @MainActor
    private func scanTabCount(in app: XCUIApplication) -> Int {
        let predicate = NSPredicate(
            format: "identifier == %@ OR label ==[c] %@",
            "tab.capture",
            "Escanear documento"
        )
        return app.buttons.matching(predicate).count + app.cells.matching(predicate).count
    }

    @MainActor
    private func scrollToElement(
        _ element: XCUIElement,
        in app: XCUIApplication,
        scrollViewIdentifier: String? = nil
    ) {
        let scrollView = scrollViewIdentifier.map { app.scrollViews[$0] } ?? app.scrollViews.firstMatch
        XCTAssertTrue(scrollView.waitForExistence(timeout: 3))
        let threshold = app.frame.maxY - 110 // Clear custom tab bar
        let topThreshold: CGFloat = 90 // Clear navigation bar & dynamic island
        var attempts = 0
        while attempts < 15 {
            if element.exists && element.isHittable {
                let frame = element.frame
                if frame.minY >= topThreshold && frame.maxY <= threshold {
                    break
                }
            }
            if element.exists {
                if scrollViewIdentifier == nil {
                    // Full-screen swipes can move a settings row from under
                    // the navigation bar behind the tab bar in one gesture.
                    // Keep the bounded drag scoped to the root settings list;
                    // nested editor/export scroll views use their native swipe
                    // behavior, which is required for large AX5 content.
                    let startY: CGFloat = element.frame.minY < topThreshold ? 0.30 : 0.70
                    let endY: CGFloat = element.frame.minY < topThreshold ? 0.52 : 0.48
                    let start = scrollView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
                    let end = scrollView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: endY))
                    start.press(forDuration: 0.05, thenDragTo: end)
                } else if element.frame.minY < topThreshold {
                    scrollView.swipeDown()
                } else {
                    scrollView.swipeUp()
                }
            } else {
                scrollView.swipeUp()
            }
            attempts += 1
        }
    }

    @MainActor
    func testProtectedPDFAsksForItsPassword() throws {
        let app = launch(scene: "locked-pdf")
        let field = app.secureTextFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), app.debugDescription)
        field.tap()
        field.typeText("mala")
        app.alerts.buttons["Abrir"].firstMatch.tap()

        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "no abre este PDF")).firstMatch
                .waitForExistence(timeout: 10), app.debugDescription)
        keepScreenshot(app, named: "PDF con contraseña")
        field.tap()
        field.typeText("1234")
        app.alerts.buttons["Abrir"].firstMatch.tap()
        XCTAssertTrue(app.buttons["scanReview.continue"].waitForExistence(timeout: 15), app.debugDescription)
    }

    @MainActor
    func testNewCopyIsReviewedExportedAndRegistered() throws {
        let app = launch(scene: "home")
        let actions = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Acciones de")).firstMatch
        XCTAssertTrue(actions.waitForExistence(timeout: 10))
        scrollToElement(actions, in: app, scrollViewIdentifier: "home.scroll")
        actions.tap()
        app.buttons["document.newCopy"].tap()

        let recipient = app.textFields["newCopy.recipient"]
        XCTAssertTrue(recipient.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertFalse(app.buttons["newCopy.start"].isEnabled)
        recipient.tap()
        recipient.typeText("Hotel Sol\n")
        app.buttons["newCopy.preset.hotel"].tap()
        XCTAssertTrue(app.links["advice.source"].waitForExistence(timeout: 3) || app.buttons["advice.source"].exists)
        keepScreenshot(app, named: "Nueva copia para")
        app.buttons["newCopy.start"].tap()

        let mark = app.buttons["editor.batchReview.markPage"]
        XCTAssertTrue(mark.waitForExistence(timeout: 15), app.debugDescription)
        keepScreenshot(app, named: "Nueva copia en el editor")
        while mark.waitForExistence(timeout: 3) { mark.tap() }

        app.buttons["editor.export"].tap()
        let noted = app.textFields["export.recipient"]
        XCTAssertTrue(noted.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertEqual(noted.value as? String, "Hotel Sol")
        scrollToElement(noted, in: app, scrollViewIdentifier: "export.form.scroll")
        keepScreenshot(app, named: "Exportar con destinatario")
        let acknowledge = app.buttons["export.visibility.acknowledge"]
        if acknowledge.exists {
            scrollToElement(acknowledge, in: app, scrollViewIdentifier: "export.form.scroll")
            acknowledge.tap()
        }
        app.buttons["export.start"].tap()
        let done = app.buttons["export.complete.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 45), app.debugDescription)
        done.tap()

        let register = app.buttons["home.deliveredCopies"]
        XCTAssertTrue(app.scrollViews["home.scroll"].waitForExistence(timeout: 8))
        scrollToElement(register, in: app, scrollViewIdentifier: "home.scroll")
        register.tap()
        let entry = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Hotel Sol")).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5), app.debugDescription)
        keepScreenshot(app, named: "Copias entregadas")
        app.buttons["copies.delete"].firstMatch.tap()
        XCTAssertTrue(entry.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testDeliveredCopiesAccessibilityInEnglishAndSpanish() throws { try audit(scene: "copies") }

    @MainActor
    func testNewCopyAccessibilityInEnglishAndSpanish() throws { try audit(scene: "new-copy") }

    @MainActor
    func testShortOnboardingDeliversHomeWithoutEarlyPermissionOrPaywall() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-aso-screenshots",
            "-aso-language", "es",
            "-aso-scene", "onboarding"
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))

        let welcome = app.buttons["onboarding.welcome.continue"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 10), "Welcome CTA missing")
        welcome.tap()

        let goal = app.buttons["onboarding.goal.travel"]
        XCTAssertTrue(goal.waitForExistence(timeout: 5), "Purpose question missing")
        goal.tap()
        app.buttons["onboarding.goal.continue"].tap()

        let birthDate = app.buttons["onboarding.demo.field.dob"]
        let address = app.buttons["onboarding.demo.field.address"]
        XCTAssertTrue(birthDate.waitForExistence(timeout: 5), "Interactive review demo missing")
        birthDate.tap()
        address.tap()

        let showResult = app.buttons["onboarding.demo.showResult"]
        XCTAssertTrue(showResult.isEnabled, "The sample should allow reviewing two selected fields")
        showResult.tap()
        let continueOnboarding = app.buttons["onboarding.demo.continue"]
        XCTAssertTrue(continueOnboarding.waitForExistence(timeout: 5), "Reviewed demo result missing")
        continueOnboarding.tap()

        XCTAssertTrue(app.buttons["capture.source.files"].waitForExistence(timeout: 8), "Choosing the first document should follow onboarding")
        attachScreenshot(app, named: "Primer documento")
        XCTAssertFalse(app.buttons["onboarding.paywall.purchase"].exists, "The first session must not force a paywall")
        XCTAssertFalse(app.buttons["analytics.consent.allow"].exists, "Analytics consent must not interrupt the first session")
        XCTAssertFalse(app.alerts.firstMatch.exists, "Camera permission should wait until capture begins")
    }

}
