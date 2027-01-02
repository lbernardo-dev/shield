import SwiftUI

// MARK: - EditorView

struct EditorView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var pm = PremiumManager.shared
    @StateObject private var vm: EditorViewModel
    private let isForcedReadOnly: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var newCopyDoc: DocumentItem?
    @State private var deliveredCopiesDoc: DocumentItem?
    @State private var inspectorTab: PrivacyInspectorTab = .detections
    @State private var panel: EditorPanel = .detect
    @State private var showPaywall = false
    @State private var paywallTrigger: PaywallTrigger = .manual
    @State private var showCancelConfirm = false
    @State private var showAccessBoundaryConfirmation = false
    @State private var accessBoundarySaveLease: AccessBoundarySaveLease?
    @State private var showPersistenceError = false
    @State private var showInspectorSheet = false
    @State private var inspectorDetent: PresentationDetent = .medium
    @State private var showsSideInspector = false
    @State private var showWatermarkConfig = false
    @State private var showSearch = false
    @State private var showReadjustReview = false
    @State private var readjustPages: [UIImage] = []
    @State private var currentPageAspect: CGFloat? = nil
    @State private var currentPageImage: UIImage? = nil
    @State private var zoomScale: CGFloat = 1
    @GestureState private var magnifyScale: CGFloat = 1
    @State private var panOffset: CGSize = .zero
    @GestureState private var dragPanOffset: CGSize = .zero

    init(doc: DocumentItem, isReadOnly: Bool = false) {
        isForcedReadOnly = isReadOnly
        _vm = StateObject(wrappedValue: EditorViewModel(doc: doc, isReadOnly: isReadOnly))
    }

    var body: some View {
        NavigationStack {
            // Let NavigationStack supply the current safe-area width, including
            // Duo's changing side rail, instead of adding a device-specific inset.
            adaptiveWorkspace
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(ShieldTheme.pageBackground(scheme))
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                editorToolbar
            }
            .toolbarBackground(ShieldTheme.pageBackground(scheme), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .alert(
            LanguageManager.shared.editor("editor_access_boundary_title"),
            isPresented: $showAccessBoundaryConfirmation
        ) {
            Button(LanguageManager.shared.editor("editor_access_boundary_save")) {
                resolveAccessBoundary(saveChanges: true)
            }
            Button(
                LanguageManager.shared.editor("editor_access_boundary_discard"),
                role: .destructive
            ) {
                resolveAccessBoundary(saveChanges: false)
            }
        } message: {
            Text(LanguageManager.shared.editor("editor_access_boundary_message"))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ShieldTheme.pageBackground(scheme).ignoresSafeArea())
        .preferredColorScheme(appState.requestedScheme)
        .onAppear {
            appState.registerActiveEditor(documentID: vm.doc.id, isForcedReadOnly: isForcedReadOnly)
            if !vm.isReadOnly && vm.needsGeometryReviewPersistence {
                _ = persistEdits()
            }
            if !vm.isReadOnly { applyPendingSearchNavigationIfPossible() }
            guard !vm.isReadOnly else {
                vm.tool = .pan
                return
            }
            if let style = appState.pendingMaskStyle {
                vm.maskStyle = style
                panel = .cover
                appState.pendingMaskStyle = nil
            }
            if let request = appState.pendingNewCopy, request.documentID == vm.doc.id {
                appState.pendingNewCopy = nil
                appState.pendingRedactionMode = nil
                startNewCopy(request)
            }
            if let mode = appState.pendingRedactionMode {
                panel = .purpose
                appState.pendingRedactionMode = nil
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(150))
                    if !vm.applyMode(mode) {
                        paywallTrigger = .featureLocked
                        showPaywall = true
                    }
                }
            }
#if DEBUG
            if ASOScreenshotMode.isEnabled {
                let scene = ASOScreenshotMode.scene
                if scene == "04-ai-ocr-detection" || scene == "04" || scene == "04-ocr-results" || scene == "ocr" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        inspectorDetent = .large
                        inspectorTab = .ocr
                        if !showsSideInspector { showInspectorSheet = true }
                    }
                } else if scene == "findings", !showsSideInspector {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        inspectorDetent = .large
                        inspectorTab = .detections
                        showInspectorSheet = true
                    }
                } else if scene == "05-antifraud-watermark" || scene == "05" || scene == "03-watermark-config" || scene == "03" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        showWatermarkConfig = true
                    }
                } else if scene == "07-find-and-cover" || scene == "07" || scene == "search" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        showSearch = true
                    }
                } else if scene == "10-irreversible-export" || scene == "10" || scene == "06-export-verification" || scene == "06" || scene == "07-exif-gps" || scene == "export" || scene == "exported" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        vm.showExportSheet = true
                    }
                }
            }
#endif
        }
        .onChange(of: pm.accessState) { oldState, newState in
            guard !isForcedReadOnly,
                  oldState.hasFullAccess,
                  !newState.hasFullAccess,
                  newState.isReadOnly
            else { return }
            guard let lease = appState.beginAccessBoundarySave(
                for: vm.doc.id,
                previousState: oldState,
                nextState: newState
            ) else {
                closeEditor()
                return
            }
            accessBoundarySaveLease = lease
            if vm.hasUnsavedChangesAtAccessBoundary {
                showAccessBoundaryConfirmation = true
            } else {
                resolveAccessBoundary(saveChanges: false)
            }
        }
        .onDisappear {
            appState.unregisterActiveEditor(documentID: vm.doc.id)
        }
        .task {
            // OCR bootstrap publishes its loading state. Let the initial
            // SwiftUI layout finish before starting that state transition.
            await Task.yield()
            guard !Task.isCancelled else { return }
            guard !vm.isReadOnly else { return }
            vm.bootstrapOCRSuggestionsIfNeeded()
            vm.bootstrapFaceSuggestionsIfNeeded()
        }
        .onChange(of: vm.doc.fields.ocrFaceSuggestions) { oldValue, newValue in
            guard !vm.isReadOnly, oldValue != newValue else { return }
            persistReading()
        }
        .onChange(of: vm.doc.fields.ocrDismissedFaceSuggestionIDs) { oldValue, newValue in
            guard !vm.isReadOnly, oldValue != newValue else { return }
            persistReading()
        }
        .onChange(of: vm.needsGeometryReviewPersistence) { oldValue, newValue in
            guard !vm.isReadOnly, !oldValue, newValue else { return }
            DispatchQueue.main.async {
                guard vm.needsGeometryReviewPersistence else { return }
                _ = persistEdits()
            }
        }
        .onChange(of: vm.doc.fields.ocrPageEvidence) { oldValue, newValue in
            if !vm.isReadOnly, oldValue != newValue { persistReading() }
            applyPendingSearchNavigationIfPossible()
        }
        .onChange(of: appState.searchQuery) { _, newQuery in
            guard newQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            appState.pendingDocumentSearchDocumentID = nil
            appState.pendingDocumentSearchPageIndex = nil
        }
        .overlay {
            if showPersistenceError {
                ShieldErrorCard(
                    title: LanguageManager.shared.common("common_error"),
                    message: LanguageManager.shared.capture("capture_error_storage_write"),
                    scheme: scheme,
                    dismissLabel: LanguageManager.shared.common("common_ok"),
                    dismissAction: { showPersistenceError = false },
                    accessibilityIdentifier: "editor.persistenceError"
                )
                .transition(reduceMotion ? .opacity : .scale(scale: 0.98).combined(with: .opacity))
                .zIndex(500)
            }
        }
        .animation(reduceMotion ? nil : ShieldMotion.state, value: showPersistenceError)
        .task(id: "\(vm.currentImageFileName ?? "")|\(vm.doc.imageAdjustment?.cacheSignature ?? "none")") {
            guard let fileName = vm.currentImageFileName else {
                currentPageImage = nil
                currentPageAspect = nil
                return
            }
            let image = await ImagePreviewCache.shared.image(
                for: fileName,
                isVaulted: vm.doc.isVaulted,
                adjustment: vm.doc.imageAdjustment
            )
            guard !Task.isCancelled else { return }
            currentPageImage = image
            if let image, image.size.height > 0 {
                currentPageAspect = image.size.width / image.size.height
            } else {
                currentPageAspect = nil
            }
            zoomScale = 1
        }
        .onChange(of: vm.showOCRSheet) { _, requested in
            guard requested else { return }
            vm.showOCRSheet = false
            inspectorTab = .ocr
            if !showsSideInspector { showInspectorSheet = true }
        }
        .onChange(of: vm.currentPage) { _, _ in
            setZoom(1)
        }
        .sheet(isPresented: $vm.showExportSheet) {
            SheetContainer(detents: [.large], background: ShieldTheme.pageBackground(scheme)) {
                ExportSheetView(
                    doc: vm.doc,
                    redactions: vm.redactions,
                    pageRedactions: vm.allPageRedactions,
                    watermark: vm.watermark,
                    lang: appState.language,
                    currentPage: vm.currentPage,
                    currentImageFileName: vm.currentImageFileName,
                    preferredOutputFormat: vm.preferredExportFormat,
                    isPresented: $vm.showExportSheet,
                    onDone: {
                        guard persistEdits() else {
                            vm.showExportSheet = false
                            return
                        }
                        vm.showExportSheet = false
                        closeEditor()
                    },
                    onReview: { requestedPage in
                        if let pendingPage = requestedPage ?? vm.batchReviewPendingPageIndices.first {
                            vm.goToPage(pendingPage)
                        }
                        inspectorTab = .detections
                        panel = .detect
                        persistEdits()
                        vm.showExportSheet = false
                        if !showsSideInspector {
                            Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(250))
                                showInspectorSheet = true
                            }
                        }
                    },
                    onProtectRemaining: { rectsByPage in
                        vm.protectByPage(rectsByPage)
                        _ = persistEdits()
                    }
                )
            }
            .preferredColorScheme(appState.requestedScheme)
        }
        .documentCopySheets(newCopy: $newCopyDoc, delivered: $deliveredCopiesDoc) { _ in
            guard let request = appState.pendingNewCopy else { return }
            appState.pendingNewCopy = nil
            startNewCopy(request)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(isPresented: $showPaywall, trigger: paywallTrigger)
                .environmentObject(appState)
                .preferredColorScheme(appState.requestedScheme)
        }
        .sheet(isPresented: $showWatermarkConfig) {
            WatermarkConfigView(
                watermark: vm.watermark,
                lang: appState.language,
                isPresented: $showWatermarkConfig
            ) { newWatermark in
                vm.setWatermark(newWatermark)
            }
            .preferredColorScheme(appState.requestedScheme)
        }
        .sheet(isPresented: $showSearch) {
            SearchAndCoverView(vm: vm, isPresented: $showSearch)
                .preferredColorScheme(appState.requestedScheme)
        }
        .sheet(isPresented: $showInspectorSheet) {
            NavigationStack {
                privacyInspector
                    .navigationTitle(LanguageManager.shared.editor("editor_privacy"))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(LanguageManager.shared.editor("editor_done")) {
                                showInspectorSheet = false
                            }
                            .accessibilityIdentifier("editor.inspector.close")
                        }
                    }
            }
            .presentationDetents([.medium, .large], selection: $inspectorDetent)
            .presentationDragIndicator(.visible)
            .preferredColorScheme(appState.requestedScheme)
        }
        .onChange(of: inspectorTab) { _, tab in
            if tab == .ocr { inspectorDetent = .large }
        }
        .sheet(isPresented: $vm.showPresetPicker) {
            RedactionPresetPickerSheet(lang: appState.language) { preset in
                vm.applyPreset(preset, lang: appState.language)
            }
            .preferredColorScheme(appState.requestedScheme)
        }
        .fullScreenCover(isPresented: $showReadjustReview) {
            ScanReviewView(
                pages: readjustPages,
                initialAdjustments: {
                    guard vm.doc.originalPageFileNames?.count == readjustPages.count,
                          vm.doc.pageTransforms.count == readjustPages.count else {
                        // Legacy documents have no immutable original. Starting
                        // from identity prevents their baked adjustments from
                        // being applied a second time.
                        return Array(repeating: .default, count: readjustPages.count)
                    }
                    return vm.doc.pageTransforms.map(ScanPageAdjustment.init(documentTransform:))
                }(),
                onCancel: {
                    showReadjustReview = false
                    readjustPages = []
                },
                onConfirm: { adjustedPages, _, transforms in
                    guard let savedDocument = appState.replaceRenderedPages(
                        for: vm.documentSnapshot,
                        with: adjustedPages,
                        transforms: transforms
                    ) else {
                        showPersistenceError = true
                        showReadjustReview = false
                        readjustPages = []
                        return
                    }
                    vm.adoptSavedDocument(savedDocument)
                    showReadjustReview = false
                    readjustPages = []
                }
            )
            .environmentObject(appState)
        }
    }

    @discardableResult
    private func persistEdits() -> Bool {
        guard !vm.isReadOnly else { return true }
        guard appState.updateDocument(vm.documentSnapshot) else {
            showPersistenceError = true
            return false
        }
        vm.markSaved()
        return true
    }

    /// Keeps what was read without saving the person's edits for them: leaving without saving must still discard those.
    private func persistReading() {
        guard appState.updateDocument(vm.readingSnapshot) else {
            showPersistenceError = true
            return
        }
        vm.markReadingSaved()
    }

    private func closeEditor() {
        if vm.hasOnlyNewlyViewedPages { _ = appState.updateDocument(vm.documentSnapshot) }
        appState.unregisterActiveEditor(documentID: vm.doc.id)
        appState.selectedDoc = nil
        dismiss()
    }

    private func resolveAccessBoundary(saveChanges: Bool) {
        guard let lease = accessBoundarySaveLease else {
            closeEditor()
            return
        }
        if saveChanges {
            let snapshot = vm.snapshotForAccessBoundaryCommit()
            guard let savedDocument = appState.commitAccessBoundarySnapshot(snapshot, using: lease) else {
                showPersistenceError = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showAccessBoundaryConfirmation = true
                }
                return
            }
            vm.markAccessBoundarySnapshotSaved(savedDocument)
        } else {
            appState.discardAccessBoundarySave(using: lease)
        }
        accessBoundarySaveLease = nil
        closeEditor()
    }

    private func persistEditsAndClose() {
        guard persistEdits() else { return }
        closeEditor()
    }

    private func applyPendingSearchNavigationIfPossible() {
        guard appState.pendingDocumentSearchDocumentID == vm.doc.id,
              let pageIndex = vm.doc.matchingOCRPageIndices(for: appState.searchQuery).first,
              pageIndex < vm.pageCount else { return }
        vm.goToPage(pageIndex)
        appState.pendingDocumentSearchDocumentID = nil
        appState.pendingDocumentSearchPageIndex = nil
    }

    /// Moves between pages and, while any still needs a look, confirms the current one.
    private var pageBar: some View {
        let strings = LanguageManager.shared
        let pending = vm.isReadOnly ? [] : vm.batchReviewPendingPageIndices
        let hasPendingAction = !pending.isEmpty
            && (pending.contains(vm.currentPage) || nextPendingBatchReviewPage != nil)
        return HStack(spacing: ShieldTheme.s2) {
            if !hasPendingAction { Spacer(minLength: 0) }
            HStack(spacing: 0) {
                controlButton("editor_previous_page", icon: "chevron.left", enabled: vm.currentPage > 0) {
                    vm.goToPage(vm.currentPage - 1)
                }
                .keyboardShortcut(.leftArrow, modifiers: [])
                VStack(spacing: 0) {
                    Text(strings.editor("editor_page_indicator", vm.currentPage + 1, max(vm.pageCount, 1)))
                        .shieldFont(14, weight: .semibold)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                        .monospacedDigit()
                    if !pending.isEmpty {
                        Text(strings.editor("editor_pages_pending", pending.count))
                            .shieldFont(12)
                            .foregroundStyle(ShieldTheme.warning)
                    }
                }
                .padding(.horizontal, ShieldTheme.s1)
                .accessibilityElement(children: .combine)
                controlButton("editor_next_page", icon: "chevron.right", enabled: vm.currentPage < vm.pageCount - 1) {
                    vm.goToPage(vm.currentPage + 1)
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
            }
            if hasPendingAction {
                Spacer(minLength: ShieldTheme.s2)
                if pending.contains(vm.currentPage) {
                    pageBarButton("editor_page_mark_reviewed", icon: "checkmark", action: markBatchPageReviewedAndContinue)
                        .accessibilityHint(strings.editor("editor_batch_review_mark_hint"))
                        .accessibilityIdentifier("editor.batchReview.markPage")
                } else if let nextPage = nextPendingBatchReviewPage {
                    pageBarButton("editor_batch_review_open_next", icon: "arrow.right") { vm.goToPage(nextPage) }
                        .accessibilityHint(strings.editor("editor_batch_review_open_hint"))
                        .accessibilityIdentifier("editor.batchReview.openNextPage")
                }
            } else {
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, ShieldTheme.s3)
        .frame(minHeight: 48)
        .frame(maxWidth: 640)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .animation(reduceMotion ? nil : ShieldMotion.state, value: pending)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("editor.batchReview.banner")
    }

    private func pageBarButton(_ key: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(LanguageManager.shared.editor(key), systemImage: icon)
                .shieldFont(14, weight: .semibold)
                .lineLimit(1)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .padding(.horizontal, ShieldTheme.s3)
                .frame(minHeight: 36)
                .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
                .overlay {
                    RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                        .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
    }

    private func markBatchPageReviewedAndContinue() {
        let nextPage = nextPendingBatchReviewPage
        vm.markCurrentBatchPageReviewed()
        guard persistEdits() else {
            showPersistenceError = true
            return
        }
        if let nextPage { vm.goToPage(nextPage) }
    }

    private var nextPendingBatchReviewPage: Int? {
        vm.batchReviewPendingPageIndices.first { $0 > vm.currentPage }
            ?? vm.batchReviewPendingPageIndices.first { $0 != vm.currentPage }
    }

    private var compactWorkspace: some View {
        VStack(spacing: 0) {
            if vm.pageCount > 1 || !vm.batchReviewPendingPageIndices.isEmpty && !vm.isReadOnly { pageBar }
            canvasArea
            if !vm.isReadOnly { dock.fixedSize(horizontal: false, vertical: true) }
        }
    }

    private var dock: some View {
        EditorDock(
            vm: vm,
            panel: $panel,
            lang: appState.language,
            isPro: pm.isPro,
            onOpenList: showsSideInspector ? nil : {
                inspectorTab = vm.activeRedactionID == nil ? .detections : .mask
                showInspectorSheet = true
            },
            onOpenProfiles: { vm.showPresetPicker = true },
            onOpenWatermark: { showWatermarkConfig = true },
            onOpenSearch: { showSearch = true },
            onOpenScanReview: openReadjustReview,
            onLocked: showLocked
        )
    }

    private func showLocked(_ feature: PremiumFeature) {
        let trigger: PaywallTrigger = feature == .advancedStyles ? .styleLocked : .featureLocked
        PremiumManager.recordFeatureGate(feature, trigger: trigger)
        paywallTrigger = trigger
        showPaywall = true
    }

    private var adaptiveWorkspace: some View {
        GeometryReader { geometry in
            // With very large text a tall window gives the document its space; the list opens as a sheet.
            let hasRoom = !dynamicTypeSize.isAccessibilitySize || geometry.size.width > geometry.size.height
            let isWide = horizontalSizeClass == .regular && geometry.size.width >= 620 && hasRoom
            Group {
                if isWide && !vm.isReadOnly {
                    regularWorkspace
                } else {
                    compactWorkspace
                }
            }
            .onChange(of: isWide, initial: true) { _, wide in
                showsSideInspector = wide
                if wide { showInspectorSheet = false }
            }
            .onChange(of: vm.activeRedactionID) { _, id in
                if isWide { inspectorTab = id == nil ? .detections : .mask }
            }
        }
    }

    private var regularWorkspace: some View {
        GeometryReader { geo in
            // The system places both parts around a fold; without one the tools stay beside the document.
            if #available(iOS 27.1, *), DuoVerticalDivisionReader.hasFold(in: geo) {
                duoRegularWorkspace
            } else {
                legacyRegularWorkspace(containerWidth: geo.size.width)
            }
        }
    }

    @available(iOS 27.1, *)
    private var duoRegularWorkspace: some View {
        ArrangementView {
            compactWorkspace
        } secondary: {
            privacyInspector
                .frame(
                    minWidth: 280,
                    maxWidth: .infinity
                )
                .background(ShieldTheme.pageBackground(scheme))
        }
        .arrangementViewStyle(.split)
    }

    private func legacyRegularWorkspace(containerWidth: CGFloat) -> some View {
        HStack(spacing: 0) {
            compactWorkspace
            Rectangle()
                .fill(ShieldTheme.line(scheme))
                .frame(width: 0.5)
            privacyInspector
                .frame(width: inspectorWidth(for: containerWidth))
        }
    }

    private func inspectorWidth(for containerWidth: CGFloat) -> CGFloat {
        min(340, max(280, containerWidth * 0.32))
    }

    private var privacyInspector: some View {
        EditorPrivacyInspector(
            vm: vm,
            lang: appState.language,
            isPro: pm.isPro,
            searchQuery: appState.searchQuery,
            activeTab: $inspectorTab,
            onPersist: persistReading,
            onTriggerPaywall: { showLocked(.advancedStyles) }
        )
    }

    @ToolbarContentBuilder
    private var editorToolbar: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .cancellationAction) {
                closeButton
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .cancellationAction) {
                closeButton
            }
        }
        ToolbarItem(placement: .principal) {
            documentTitle
        }
        if #available(iOS 26.0, *) {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !vm.isReadOnly {
                    if vm.hasUnsavedChanges {
                        saveButton
                    }
                    moreActionsMenu
                }
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !vm.isReadOnly {
                    if vm.hasUnsavedChanges {
                        saveButton
                    }
                    moreActionsMenu
                }
            }
        }
        if #available(iOS 27.0, *) {
            ToolbarItem(placement: .topBarPinnedTrailing) {
                exportButton
            }
        } else {
            ToolbarItem(placement: .confirmationAction) {
                exportButton
            }
        }
    }

    private var documentTitle: some View {
        VStack(spacing: 0) {
            Text(vm.doc.title)
                .shieldHeading(14)
                .foregroundStyle(ShieldTheme.primary(scheme))
            if !vm.isReadOnly {
                Text(LanguageManager.shared.editor(
                    vm.hasUnsavedChanges ? "editor_state_unsaved" : "editor_state_saved"))
                    .shieldFont(11)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                    .contentTransition(.opacity)
            }
        }
        .lineLimit(1)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .animation(reduceMotion ? nil : ShieldMotion.state, value: vm.hasUnsavedChanges)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            vm.isReadOnly
                ? vm.doc.title
                : "\(vm.doc.title), \(LanguageManager.shared.editor(vm.hasUnsavedChanges ? "editor_state_unsaved" : "editor_state_saved"))"
        )
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("editor.title")
    }

    private var closeButton: some View {
        DockIconAction(LanguageManager.shared.common("common_cancel"), icon: "xmark") {
            if vm.isReadOnly || !vm.hasUnsavedChanges {
                closeEditor()
            } else {
                showCancelConfirm = true
            }
        }
        .keyboardShortcut(.cancelAction)
        .accessibilityIdentifier("editor.close")
        .confirmationDialog(
            LanguageManager.shared.editor("editor_exit_confirm"),
            isPresented: $showCancelConfirm,
            titleVisibility: .visible
        ) {
            Button(LanguageManager.shared.editor("editor_save_and_exit")) {
                showCancelConfirm = false
                persistEditsAndClose()
            }
            Button(LanguageManager.shared.editor("editor_exit"), role: .destructive) {
                showCancelConfirm = false
                closeEditor()
            }
            Button(LanguageManager.shared.editor("editor_keep_editing"), role: .cancel) {
                showCancelConfirm = false
            }
        } message: {
            Text(LanguageManager.shared.editor("editor_exit_warning"))
        }
    }

    private var originalPreviewButton: some View {
        Button {
            withAnimation(reduceMotion ? nil : ShieldMotion.state) {
                vm.isPeekingOriginal.toggle()
                if vm.isPeekingOriginal { vm.isSplitViewActive = false }
            }
        } label: {
            Image(systemName: vm.isPeekingOriginal ? "eye.slash.fill" : "eye")
                .font(.system(size: 16, weight: .medium))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .foregroundStyle(vm.isPeekingOriginal ? ShieldTheme.warning : ShieldTheme.primary(scheme))
        .sensoryFeedback(.impact(weight: .light), trigger: vm.isPeekingOriginal) { _, _ in ShieldHaptics.isEnabled }
        .accessibilityLabel(LanguageManager.shared.editor(
            vm.isPeekingOriginal ? "editor_original_preview_hide" : "editor_original_preview_show"
        ))
        .accessibilityIdentifier("editor.original")
    }

    private func startNewCopy(_ request: NewCopyRequest) {
        panel = .detect
        Task { await vm.prepareNewCopy(request, lang: appState.language) }
    }

    private var moreActionsMenu: some View {
        Menu {
            Section {
                DocumentCopyActions(
                    onNewCopy: { newCopyDoc = vm.doc }, onDelivered: { deliveredCopiesDoc = vm.doc })
            }

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    vm.isSplitViewActive.toggle()
                    if vm.isSplitViewActive {
                        vm.isPeekingOriginal = false
                    }
                }
                if ShieldHaptics.isEnabled { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
            } label: {
                Label(
                    LanguageManager.shared.editor("editor_comparison_lens_before_after"),
                    systemImage: vm.isSplitViewActive ? "rectangle.split.2x1.fill" : "rectangle.split.2x1"
                )
            }

            Button {
                vm.showPresetPicker = true
            } label: {
                Label(
                    LanguageManager.shared.editor("editor_protection_profiles_title"),
                    systemImage: "wand.and.stars"
                )
            }
            .accessibilityIdentifier("editor.menu.presets")

            Button {
                vm.showOCRSheet = true
            } label: {
                Label(
                    LanguageManager.shared.model("model_detected_fields"),
                    systemImage: "text.viewfinder"
                )
            }

            Button(action: openReadjustReview) {
                Label(
                    LanguageManager.shared.capture("capture_adjustments"),
                    systemImage: "camera.filters"
                )
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ShieldTheme.primary(scheme))
                .frame(width: 44, height: 44)
                .background(ShieldTheme.rowBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
                .overlay {
                    RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                        .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
                }
        }
        .accessibilityLabel(LanguageManager.shared.common("common_more"))
        .accessibilityIdentifier("editor.moreActions")
    }

    private var saveButton: some View {
        Button {
            if persistEdits() { vm.notice = LanguageManager.shared.editor("editor_state_saved") }
        } label: {
            Label(LanguageManager.shared.common("common_save"), systemImage: "checkmark")
        }
        .disabled(!vm.hasUnsavedChanges)
        .tint(vm.hasUnsavedChanges ? ShieldTheme.success : ShieldTheme.tertiary(scheme))
        .accessibilityLabel(LanguageManager.shared.common("common_save"))
        .keyboardShortcut("s", modifiers: .command)
        .accessibilityIdentifier("editor.save")
    }

    private var exportButton: some View {
        Button {
            vm.showExportSheet = true
        } label: {
            Label(LanguageManager.shared.editor("editor_export"), systemImage: "square.and.arrow.up")
                .foregroundStyle(ShieldTheme.accentText)
        }
        .buttonStyle(.borderedProminent)
        .tint(ShieldTheme.accent(scheme))
        .accessibilityLabel(LanguageManager.shared.editor("editor_export"))
        .keyboardShortcut("e", modifiers: [.command, .shift])
        .accessibilityIdentifier("editor.export")
    }

    private func openReadjustReview() {
        let fileNames: [String]
        if let originals = vm.doc.originalPageFileNames, !originals.isEmpty {
            fileNames = originals
        } else if let all = vm.doc.pageFileNames, !all.isEmpty {
            fileNames = all
        } else if let first = vm.doc.imageFileName {
            fileNames = [first]
        } else {
            fileNames = []
        }
        let pages = fileNames.compactMap {
            AppState.loadImage(fileName: $0, isVaulted: vm.doc.isVaulted)
        }
        guard !pages.isEmpty else { return }
        readjustPages = pages
        showReadjustReview = true
    }

    // MARK: - Canvas area

    private func canvasSize(available: CGSize, isLandscape: Bool) -> CGSize {
        guard vm.currentImageFileName != nil else {
            let w = max(50, available.width - 32)
            let maxH = max(50, available.height - 32)
            return CGSize(width: w, height: min(w / 1.6, maxH))
        }
        let aspect = DocumentCoordinateTransform.adjustedAspect(
            currentPageAspect ?? 1.6,
            using: vm.doc.imageAdjustment
        )
        return DocumentCoordinateTransform.contentAspectFitRect(
            in: available,
            contentAspect: aspect,
            horizontalPadding: 16,
            verticalPadding: 16
        ).size
    }

    private var canvasArea: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            // Undo, compare and zoom keep their own strip, so they never cover the document.
            let controlsHeight: CGFloat = 80
            let sz = canvasSize(
                available: CGSize(width: geo.size.width, height: geo.size.height - controlsHeight),
                isLandscape: isLandscape
            )
            let canvasW = sz.width
            let canvasH = sz.height
            let currentPage = vm.currentPage
            let localSearchOccurrences = vm.doc.localSearchOccurrences(
                for: appState.searchQuery,
                pageIndex: currentPage
            )
            let effectiveZoom = min(4, max(1, zoomScale * magnifyScale))

            let effectivePan = (effectiveZoom > 1 || vm.tool == .pan)
                ? CGSize(width: panOffset.width + dragPanOffset.width, height: panOffset.height + dragPanOffset.height)
                : CGSize.zero

            ZStack {
                GuillocheBackground()

                canvasStatus
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .padding(.top, ShieldTheme.s2)
                    .padding(.horizontal, ShieldTheme.s4)
                    .zIndex(3)

                ScrollView([.horizontal, .vertical]) {
                    ZStack {
                        DocumentCanvas(
                            vm: vm,
                            canvasSize: CGSize(width: canvasW, height: canvasH),
                            effectiveZoom: effectiveZoom,
                            localSearchOccurrences: localSearchOccurrences,
                            showsFindings: panel == .detect && !vm.isReadOnly,
                            preloadedImage: currentPageImage
                        )
                        .allowsHitTesting(!vm.isReadOnly)
                        .frame(width: canvasW, height: canvasH)
                        .background {
                            // Same corners as the drawn documents.
                            RoundedRectangle(cornerRadius: 8 + ShieldTheme.edge)
                                .fill(ShieldTheme.outline(scheme))
                                .padding(-ShieldTheme.edge / effectiveZoom)
                        }
                        .scaleEffect(effectiveZoom)
                        .offset(x: effectivePan.width, y: effectivePan.height)
                    }
                    .frame(
                        width: max(geo.size.width, canvasW * effectiveZoom),
                        height: max(geo.size.height, canvasH * effectiveZoom)
                    )
                }
                .scrollDisabled(true)
                .scrollEdgeEffectStyleIfAvailable()
                .scrollIndicators(.hidden)
                .simultaneousGesture(
                    MagnifyGesture(minimumScaleDelta: 0.01)
                        .updating($magnifyScale) { value, state, _ in
                            state = value.magnification
                        }
                        .onEnded { value in
                            zoomScale = min(4, max(1, zoomScale * value.magnification))
                            if zoomScale <= 1 {
                                panOffset = .zero
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 8)
                        .updating($dragPanOffset) { value, state, _ in
                            guard effectiveZoom > 1, vm.tool == .pan else { return }
                            state = value.translation
                        }
                        .onEnded { value in
                            guard effectiveZoom > 1, vm.tool == .pan else { return }
                            let maxPanX = max(0, (canvasW * effectiveZoom - geo.size.width) / 2 + 180)
                            let maxPanY = max(0, (canvasH * effectiveZoom - geo.size.height) / 2 + 180)
                            let newW = min(maxPanX, max(-maxPanX, panOffset.width + value.translation.width))
                            let newH = min(maxPanY, max(-maxPanY, panOffset.height + value.translation.height))
                            panOffset = CGSize(width: newW, height: newH)
                        }
                )
                .onTapGesture(count: 2) {
                    guard vm.activeRedactionID == nil,
                          !vm.isDraggingRedaction,
                          !vm.isResizingRedaction else { return }
                    withAnimation(reduceMotion ? nil : .snappy) {
                        setZoom(zoomScale > 1 ? 1 : 2)
                    }
                }

                canvasControls(effectiveZoom: effectiveZoom)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .padding(.horizontal, ShieldTheme.s4)
                    .padding(.bottom, ShieldTheme.s2)
                    .zIndex(2)
            }
            .onChange(of: geo.size) { oldSize, newSize in
                guard oldSize.width > 0, oldSize.height > 0, zoomScale > 1 else { return }
                panOffset = DocumentCoordinateTransform.preserveFocalPoint(
                    oldSize: oldSize,
                    newSize: newSize,
                    currentPan: panOffset,
                    effectiveZoom: zoomScale
                )
            }
        }
        .frame(maxWidth: .infinity)
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("editor.canvasArea")
    }

    // MARK: - Canvas controls

    private func canvasControls(effectiveZoom: CGFloat) -> some View {
        HStack(spacing: ShieldTheme.s2) {
            if !vm.isReadOnly {
                controlGroup {
                    controlButton("editor_undo", icon: "arrow.uturn.backward", enabled: vm.canUndo) { vm.undo() }
                        .keyboardShortcut("z", modifiers: .command)
                        .accessibilityIdentifier("editor.undo")
                    controlButton("editor_redo", icon: "arrow.uturn.forward", enabled: vm.canRedo) { vm.redo() }
                        .keyboardShortcut("z", modifiers: [.command, .shift])
                        .accessibilityIdentifier("editor.redo")
                }
            }
            Spacer(minLength: 0)
            controlGroup {
                if !vm.isReadOnly {
                    if effectiveZoom > 1 {
                        // While zoomed in, one finger either covers or moves the page.
                        controlButton(
                            vm.tool == .pan ? "editor_tool_rect" : "editor_tool_pan",
                            icon: vm.tool == .pan ? "rectangle.dashed" : "hand.draw"
                        ) { vm.tool = vm.tool == .pan ? .rect : .pan }
                        .accessibilityIdentifier("editor.tool.pan")
                    }
                    originalPreviewButton
                }
                if effectiveZoom > 1 {
                    controlButton("editor_zoom_out", icon: "minus.magnifyingglass") {
                        setZoom(max(1, zoomScale - 0.5))
                    }
                    .keyboardShortcut("-", modifiers: .command)
                    Button { setZoom(1) } label: {
                        Text(effectiveZoom, format: .percent.precision(.fractionLength(0)))
                            .font(.system(size: 13, weight: .semibold))
                            .monospacedDigit()
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(.rect)
                    }
                    .accessibilityLabel(LanguageManager.shared.editor("editor_reset_zoom"))
                }
                controlButton("editor_zoom_in", icon: "plus.magnifyingglass", enabled: zoomScale < 4) {
                    setZoom(min(4, zoomScale + 0.5))
                }
                .keyboardShortcut("+", modifiers: .command)
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .foregroundStyle(ShieldTheme.primary(scheme))
    }

    private func setZoom(_ value: CGFloat) {
        withAnimation(reduceMotion ? nil : ShieldMotion.state) {
            zoomScale = value
            if value <= 1 {
                panOffset = .zero
                if !vm.isReadOnly { vm.tool = .rect }
            }
        }
    }

    private func controlGroup<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 0) { content() }
            .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
            .overlay {
                RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                    .strokeBorder(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
            }
    }

    private func controlButton(
        _ key: String, icon: String, enabled: Bool = true, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(enabled ? ShieldTheme.primary(scheme) : ShieldTheme.quaternary(scheme))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .disabled(!enabled)
        .accessibilityLabel(LanguageManager.shared.editor(key))
    }

    /// The one message over the page: what is being shown, or the result of the last action.
    @ViewBuilder
    private var canvasStatus: some View {
        let strings = LanguageManager.shared
        if vm.isPeekingOriginal {
            statusPill(strings.editor("editor_viewing_unredacted_original"), icon: "eye.fill", isWarning: true) {
                vm.isPeekingOriginal = false
            }
        } else if vm.isSplitViewActive {
            statusPill(strings.editor("editor_comparison_lens_slide_divider"), icon: "rectangle.split.2x1.fill") {
                vm.isSplitViewActive = false
            }
        } else if let notice = vm.notice {
            statusPill(notice, icon: "info.circle.fill") { vm.notice = nil }
                .task(id: notice) {
                    AccessibilityNotification.Announcement(notice).post()
                    try? await Task.sleep(for: .seconds(4))
                    if !Task.isCancelled { withAnimation(ShieldMotion.state) { vm.notice = nil } }
                }
        }
    }

    private func statusPill(
        _ text: String, icon: String, isWarning: Bool = false, close: @escaping () -> Void
    ) -> some View {
        HStack(spacing: ShieldTheme.s2) {
            Label(text, systemImage: icon)
                .shieldFont(14, weight: .semibold)
                .foregroundStyle(isWarning ? ShieldTheme.warning : ShieldTheme.primary(scheme))
                .fixedSize(horizontal: false, vertical: true)
            Button { withAnimation(reduceMotion ? nil : ShieldMotion.state, close) } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel(LanguageManager.shared.common("common_close"))
        }
        .padding(.leading, ShieldTheme.s4)
        .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
        .overlay {
            RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                .strokeBorder(
                    isWarning ? ShieldTheme.warning : ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .transition(.opacity)
    }
}

// MARK: - GuillocheBackground

/// The fine pattern of official paper, drawn once behind the document.
struct GuillocheBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        ShieldTheme.pageBackground(scheme)
            .overlay {
                if contrast != .increased {
                    let ink = ShieldTheme.guilloche(scheme)
                    Canvas { context, size in
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        let radius = min(max(size.width, 320), 520) * 0.46
                        for strand in 0..<7 {
                            context.stroke(
                                Self.rosette(center: center, radius: radius, phase: Double(strand) / 7 * 2 * .pi),
                                with: .color(ink), lineWidth: 0.6)
                        }
                    }
                }
            }
            .accessibilityHidden(true)
    }

    private static func rosette(center: CGPoint, radius: Double, phase: Double) -> Path {
        var path = Path()
        for step in 0...480 {
            let angle = Double(step) / 480 * 2 * .pi
            let reach = radius * (1 + 0.16 * sin(11 * angle + phase))
            let point = CGPoint(x: center.x + reach * cos(angle), y: center.y + reach * sin(angle))
            step == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        return path
    }
}

// MARK: - SheetContainer

struct SheetContainer<Content: View>: View {
    var detents: Set<PresentationDetent> = [.medium, .large]
    var background: Color?
    @ViewBuilder let content: () -> Content
    @Environment(\.colorScheme) var scheme

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(background ?? ShieldTheme.cardBackground(scheme))
        .presentationDetents(detents)
        .presentationDragIndicator(.visible)
        .presentationBackground(background ?? ShieldTheme.cardBackground(scheme))
    }
}

// MARK: - Conditional ScrollEdgeEffect Helper

extension View {
    @ViewBuilder
    fileprivate func scrollEdgeEffectStyleIfAvailable() -> some View {
        if #available(iOS 26, *) {
            self.scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }
}
