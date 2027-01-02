import SwiftUI
import Combine

// MARK: - EditorTool

/// What one finger does on the page.
enum EditorTool {
    case rect
    case pan
}

// MARK: - ImageAdjustment

struct ImageAdjustment: Equatable {
    var brightness: Double = 0       // -1...1
    var contrast: Double = 1.0       // 0.5...2.0
    var saturation: Double = 1.0     // 0...2
    var sharpness: Double = 0        // 0...1
    var rotation: Double = 0         // 0, 90, 180, 270
    var flipHorizontal: Bool = false
    var flipVertical: Bool = false
    var cropLeft: Double = 0
    var cropRight: Double = 0
    var cropTop: Double = 0
    var cropBottom: Double = 0

    var isDefault: Bool {
        brightness == 0 && abs(contrast - 1.0) < 0.001 &&
        abs(saturation - 1.0) < 0.001 && sharpness == 0 &&
        rotation == 0 && !flipHorizontal && !flipVertical &&
        cropLeft == 0 && cropRight == 0 && cropTop == 0 && cropBottom == 0
    }

    static let `default` = ImageAdjustment()
}

// MARK: - EditorViewModel

final class EditorViewModel: ObservableObject {
    private let forcedReadOnly: Bool
    @Published private(set) var doc: DocumentItem
    private var baselineDoc: DocumentItem
    private var ocrBootstrapTask: Task<Void, Never>? = nil
    private var ocrBootstrapRequestID: UUID?
    private var faceBootstrapTask: Task<Void, Never>? = nil
    private var cachedSearchFingerprint: String?
    private var cachedSearchResult: (lines: [SearchableLine], unreadPages: Int)?

    @Published var tool: EditorTool = .rect
    @Published var maskStyle: MaskStyle = .block
    @Published var preferredExportFormat: ProtectionProfileOutputFormat?
    @Published var redactions: [Redaction] = []
    @Published var activeRedactionID: UUID? = nil
    @Published var watermark: Watermark? = nil
    @Published var showOCRSheet: Bool = false
    @Published var showExportSheet: Bool = false
    @Published var currentPage: Int = 0
    @Published var activeMode: RedactionMode? = nil
    @Published var imageAdjustment: ImageAdjustment = .default
    @Published var isDraggingRedaction: Bool = false
    @Published var isResizingRedaction: Bool = false
    @Published var isAnalyzingOCRSuggestions: Bool = false
    @Published var isPeekingOriginal: Bool = false
    @Published var isSplitViewActive: Bool = false
    @Published var splitViewPosition: CGFloat = 0.5
    @Published var showPresetPicker: Bool = false
    /// Plain-language result of an action that found nothing to do.
    @Published var notice: String?
    @Published private(set) var needsGeometryReviewPersistence = false

    var pageCount: Int { doc.pageCount }
    var isReadOnly: Bool { forcedReadOnly || PremiumManager.shared.accessState.isReadOnly }
    var currentImageFileName: String? { doc.imageFileName(for: currentPage) }
    var batchReviewPendingPageIndices: [Int] { doc.batchReviewPendingPageIndices }
    var currentPageFaceSuggestions: [OCRFaceSuggestion] { faceSuggestions(currentPage) }

    private func faceSuggestions(_ page: Int) -> [OCRFaceSuggestion] {
        guard doc.fields.ocrFaceSuggestionsRevision == OCRService.faceSuggestionRevision else { return [] }
        let dismissed = Set(doc.fields.ocrDismissedFaceSuggestionIDs ?? [])
        return (doc.fields.ocrFaceSuggestions ?? [])
            .filter { $0.pageIndex == page && !dismissed.contains($0.id) }
            .sorted { $0.boundingRect.minX < $1.boundingRect.minX }
    }
    var currentPageUnresolvedFaceSuggestions: [OCRFaceSuggestion] {
        currentPageFaceSuggestions.filter { !isFaceSuggestionProtected($0) }
    }
    var suggestedRedactionCount: Int { Self.pendingRects(in: doc, page: currentPage, redactions: redactions).count }
    var hasUnsavedChanges: Bool { normalizedSignature(for: doc) != normalizedSignature(for: baselineDoc) }
    var hasUnsavedChangesAtAccessBoundary: Bool {
        normalizedSignature(for: snapshotForAccessBoundaryCommit()) != normalizedSignature(for: baselineDoc)
    }
    var changeCount: Int {
        guard hasUnsavedChanges else { return 0 }

        let baselineMap = Dictionary(uniqueKeysWithValues: baselineDoc.pageRedactions.map { ($0.pageIndex, $0.redactions) })
        let currentMap = Dictionary(uniqueKeysWithValues: doc.pageRedactions.map { ($0.pageIndex, $0.redactions) })
        let allPages = Set(baselineMap.keys).union(currentMap.keys)
        let changedPages = allPages.reduce(0) { partial, page in
            (baselineMap[page] ?? []) == (currentMap[page] ?? []) ? partial : (partial + 1)
        }
        let watermarkChanged = watermarkSignature(baselineDoc.watermark) == watermarkSignature(doc.watermark) ? 0 : 1
        let adjustmentChanged = baselineDoc.imageAdjustment == doc.imageAdjustment ? 0 : 1
        return max(1, changedPages + watermarkChanged + adjustmentChanged)
    }
    var allPageRedactions: [Int: [Redaction]] {
        Dictionary(uniqueKeysWithValues: doc.pageRedactions.map { ($0.pageIndex, $0.redactions) })
    }
    var documentSnapshot: DocumentItem {
        guard !isReadOnly else { return doc }
        persistCurrentPageState()
        return doc
    }

    func snapshotForAccessBoundaryCommit() -> DocumentItem {
        var snapshot = doc
        snapshot.setRedactions(redactions, for: currentPage)
        snapshot.watermark = watermark
        snapshot.imageAdjustment = storedAdjustment(for: imageAdjustment)
        return snapshot
    }

    func markAccessBoundarySnapshotSaved(_ document: DocumentItem) {
        doc = document
        baselineDoc = document
        needsGeometryReviewPersistence = false
    }

    func goToPage(_ page: Int) {
        guard page >= 0, page < pageCount else { return }
        persistCurrentPageState()
        currentPage = page
        markCurrentPageViewed()
        activeMode = nil
        redactions = doc.redactions(for: page)
        activeRedactionID = nil
    }

    private func markCurrentPageViewed() {
        guard !isReadOnly, !doc.viewedPageIndices.contains(currentPage) else { return }
        doc.viewedPageIndices.append(currentPage)
    }

    /// Opening a page is worth remembering, but is not an edit to confirm on exit.
    var hasOnlyNewlyViewedPages: Bool {
        !isReadOnly && doc.viewedPageIndices != baselineDoc.viewedPageIndices && !hasUnsavedChanges
    }

    func markCurrentBatchPageReviewed() {
        guard !isReadOnly else { return }
        guard doc.batchReviewPendingPageIndices.contains(currentPage) else { return }
        doc.batchReviewPendingPageIndices.removeAll { $0 == currentPage }
        if doc.batchReviewPendingPageIndices.isEmpty {
            doc.batchSuggestionPageIndices = []
            doc.redactionGeometryReviewedFingerprint = currentRedactionGeometryFingerprint
            doc.redactionGeometryReviewPendingFingerprint = nil
            // This aggregate event contains only the number of reviewed pages;
            // AppState sends product analytics only after explicit opt-in.
            AppState.trackEvent("batch_document_review_completed", properties: [
                "pages": String(doc.pageCount)
            ])
        }
        needsGeometryReviewPersistence = true
    }

    func isFaceSuggestionProtected(_ suggestion: OCRFaceSuggestion) -> Bool {
        let protectedRect = OCRService.protectiveFaceMaskRect(
            around: suggestion.boundingRect,
            rollDegrees: suggestion.rollDegrees
        )
        return redactions.contains { redaction in
            let overlap = redaction.rect.intersection(protectedRect)
            guard !overlap.isNull, !overlap.isEmpty else { return false }
            let maskArea = protectedRect.width * protectedRect.height
            guard maskArea > 0 else { return false }
            return overlap.width * overlap.height / maskArea >= 0.9
        }
    }

    func acceptFaceSuggestion(_ suggestion: OCRFaceSuggestion) {
        guard suggestion.pageIndex == currentPage,
              !isFaceSuggestionProtected(suggestion) else { return }
        push(redactions + [Redaction(
            rect: OCRService.protectiveFaceMaskRect(
                around: suggestion.boundingRect,
                rollDegrees: suggestion.rollDegrees
            ),
            style: .block
        )])
        AppState.trackEvent("face_redaction_suggestion_accepted", properties: [
            "page": String(currentPage),
            "confidence": String(format: "%.2f", suggestion.confidence)
        ])
    }

    func dismissFaceSuggestion(_ suggestion: OCRFaceSuggestion) {
        guard suggestion.pageIndex == currentPage else { return }
        var dismissed = Set(doc.fields.ocrDismissedFaceSuggestionIDs ?? [])
        dismissed.insert(suggestion.id)
        doc.fields.ocrDismissedFaceSuggestionIDs = dismissed.sorted { $0.uuidString < $1.uuidString }
    }

    // Drawing state
    @Published var drawingStart: CGPoint? = nil
    @Published var drawingCurrent: CGPoint? = nil

    // Undo/redo
    /// The masks of every page, so an edit that reaches several pages is one step
    /// and moving between pages does not forget what can be undone.
    struct EditorHistorySnapshot: Equatable {
        /// Where the change was made. Undoing it shows that page.
        var page: Int
        var redactions: [Int: [Redaction]]
        var imageAdjustment: ImageAdjustment
        var watermark: Watermark?

        static func == (lhs: EditorHistorySnapshot, rhs: EditorHistorySnapshot) -> Bool {
            guard lhs.redactions == rhs.redactions,
                  lhs.imageAdjustment == rhs.imageAdjustment else { return false }
            switch (lhs.watermark, rhs.watermark) {
            case (nil, nil): return true
            case let (l?, r?):
                return l.text == r.text
                    && l.opacity == r.opacity
                    && l.isRepeating == r.isRepeating
                    && l.colorHex == r.colorHex
                    && l.recipient == r.recipient
                    && l.purpose == r.purpose
                    && l.includesDate == r.includesDate
            default: return false
            }
        }
    }

    private var history: [EditorHistorySnapshot] = []
    private var historyIdx: Int = 0

    private var currentSnapshot: EditorHistorySnapshot {
        var pages = Dictionary(
            doc.pageRedactions.map { ($0.pageIndex, $0.redactions) }, uniquingKeysWith: { _, last in last })
        pages[currentPage] = redactions
        return EditorHistorySnapshot(
            page: currentPage, redactions: pages.filter { !$0.value.isEmpty },
            imageAdjustment: imageAdjustment, watermark: watermark)
    }

    private func restore(_ snap: EditorHistorySnapshot, showing page: Int) {
        currentPage = min(max(0, page), max(0, pageCount - 1))
        markCurrentPageViewed()
        activeRedactionID = nil
        for index in Set(doc.pageRedactions.map(\.pageIndex)).union(snap.redactions.keys) {
            doc.setRedactions(snap.redactions[index] ?? [], for: index)
        }
        redactions = snap.redactions[currentPage] ?? []
        imageAdjustment = snap.imageAdjustment
        watermark = snap.watermark
    }

    private var redactionTransformBaseline: [Redaction]? = nil

    var canUndo: Bool { historyIdx > 0 }
    var canRedo: Bool { historyIdx < history.count - 1 }

    init(doc: DocumentItem, isReadOnly: Bool = false) {
        forcedReadOnly = isReadOnly
        self.doc = doc
        self.baselineDoc = doc
        let currentGeometryFingerprint = RedactionReviewGate.fingerprint(
            pageTransforms: doc.pageTransforms,
            imageAdjustment: doc.imageAdjustment,
            rasterBackedTypedDocument: doc.usesRasterBackedTypedDocumentCoordinates
        )
        let reviewedGeometryFingerprint = doc.redactionGeometryReviewedFingerprint
            ?? RedactionReviewGate.identityFingerprint
        let hasPendingQueueForCurrentGeometry =
            doc.redactionGeometryReviewPendingFingerprint == currentGeometryFingerprint &&
            !doc.batchReviewPendingPageIndices.isEmpty
        let geometryNeedsReview = currentGeometryFingerprint != reviewedGeometryFingerprint
        let pendingQueueGeometryChanged = doc.redactionGeometryReviewPendingFingerprint != nil &&
            doc.redactionGeometryReviewPendingFingerprint != currentGeometryFingerprint
        if !isReadOnly && ((geometryNeedsReview && !hasPendingQueueForCurrentGeometry) || pendingQueueGeometryChanged) {
            let pendingPages = RedactionReviewGate.pendingPageIndices(
                existing: doc.batchReviewPendingPageIndices,
                pageCount: doc.pageCount
            )
            if pendingPages != doc.batchReviewPendingPageIndices ||
                doc.redactionGeometryReviewPendingFingerprint != currentGeometryFingerprint {
                self.doc.batchReviewPendingPageIndices = pendingPages
                self.doc.redactionGeometryReviewPendingFingerprint = currentGeometryFingerprint
                self.needsGeometryReviewPersistence = true
            }
        }
        self.redactions = doc.redactions(for: 0)
        self.watermark = doc.watermark
        if let stored = doc.imageAdjustment {
            self.imageAdjustment = ImageAdjustment(
                brightness: stored.brightness,
                contrast: stored.contrast,
                saturation: stored.saturation,
                sharpness: stored.sharpness,
                rotation: stored.rotation,
                flipHorizontal: stored.flipHorizontal,
                flipVertical: stored.flipVertical,
                cropLeft: stored.cropLeft,
                cropRight: stored.cropRight,
                cropTop: stored.cropTop,
                cropBottom: stored.cropBottom
            )
        }
        self.history = [currentSnapshot]
        self.historyIdx = 0
        if !isReadOnly, !doc.viewedPageIndices.contains(0) { self.doc.viewedPageIndices.append(0) }
        let suggestions = Self.pendingRects(in: doc, page: 0, redactions: redactions)
        if !suggestions.isEmpty {
            AppState.trackEvent("risk_detected", properties: [
                "kind": doc.kind.rawValue,
                "count": String(suggestions.count)
            ])
        }
    }

    // MARK: - History

    func commitCurrentStateToHistory() {
        let currentSnap = currentSnapshot
        guard history.isEmpty || history[historyIdx] != currentSnap else { return }
        history = Array(history.prefix(historyIdx + 1))
        history.append(currentSnap)
        historyIdx = history.count - 1
        persistCurrentPageState()
    }

    private func push(_ next: [Redaction]) {
        redactions = next
        commitCurrentStateToHistory()
    }

    func undo() {
        guard canUndo else { return }
        let changedPage = history[historyIdx].page
        historyIdx -= 1
        let snap = history[historyIdx]
        let geometryChanged = requirePageReviewIfGeometryChanged(from: imageAdjustment, to: snap.imageAdjustment)
        restore(snap, showing: changedPage)
        persistCurrentPageState()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    func redo() {
        guard canRedo else { return }
        historyIdx += 1
        let snap = history[historyIdx]
        let geometryChanged = requirePageReviewIfGeometryChanged(from: imageAdjustment, to: snap.imageAdjustment)
        restore(snap, showing: snap.page)
        persistCurrentPageState()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    // MARK: - Drawing

    func beginDraw(at point: CGPoint) {
        guard tool == .rect else { return }
        drawingStart = point
        drawingCurrent = point
    }

    func updateDraw(to point: CGPoint) {
        guard drawingStart != nil else { return }
        drawingCurrent = point
    }

    func endDraw() {
        guard let start = drawingStart, let current = drawingCurrent else { return }
        drawingStart = nil
        drawingCurrent = nil

        let x = min(start.x, current.x)
        let y = min(start.y, current.y)
        let w = abs(current.x - start.x)
        let h = abs(current.y - start.y)
        guard w > 0.01 && h > 0.01 else { return }

        let r = Redaction(rect: CGRect(x: x, y: y, width: w, height: h), style: maskStyle)
        push(redactions + [r])
        AppState.trackEvent("redaction_applied", properties: ["source": "manual_draw"])
    }

    var drawingRect: CGRect? {
        guard let start = drawingStart, let current = drawingCurrent else { return nil }
        return CGRect(
            x: min(start.x, current.x),
            y: min(start.y, current.y),
            width: abs(current.x - start.x),
            height: abs(current.y - start.y)
        )
    }

    // MARK: - Redaction ops

    /// What detection found on the current page, ready to show, hide or reveal one by one.
    var detectedItems: [AutoRedactions.DetectedItem] {
        pageEvidence(currentPage).map(AutoRedactions.detectedItems(in:)) ?? []
    }

    private func pageEvidence(_ page: Int) -> OCRPageEvidence? {
        doc.fields.ocrPageEvidence?.first { $0.pageIndex == page }
    }

    /// Area around a printed "Firma"/"Signature" label. Offered for review, or covered by a preset
    /// that promises it: handwriting cannot be read reliably.
    var signatureRects: [CGRect] { signatureRects(currentPage) }

    private func signatureRects(_ page: Int) -> [CGRect] {
        let label = #"^\W*(?:firma(?:do)?|signature|signed)\b"#
        return (pageEvidence(page)?.observations ?? [])
            .filter { $0.text.range(of: label, options: [.regularExpression, .caseInsensitive]) != nil }
            .map { line in
                CGRect(
                    x: line.boundingRect.minX - 0.01,
                    y: line.boundingRect.minY,
                    width: max(line.boundingRect.width + 0.02, 0.32),
                    height: line.boundingRect.height + 0.09
                ).intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
            }
    }

    /// Zones offered by the fields tool: the ones read on this page, or the template without them.
    var fieldBoxes: [FieldBox] {
        let items = detectedItems
        guard items.isEmpty else {
            return items.flatMap { item in
                zip(item.rects, item.textRects).map {
                    FieldBox(rect: $0, label: item.kind.title(lang: LanguageManager.shared.current), textRect: $1)
                }
            }
        }
        return currentPage == 0 ? DocumentFieldBoxes.boxes(for: doc.kind) : []
    }

    /// Takes the printed text, not its margin: a mask fitted to the text protects it.
    func isProtected(_ textRects: [CGRect]) -> Bool {
        textRects.allSatisfy { AutoRedactions.hides($0, by: redactions) }
    }

    func protect(_ rects: [CGRect]) {
        let missing = rects.filter { !AutoRedactions.hides($0, by: redactions) }
        guard !missing.isEmpty else { return }
        push(redactions + missing.map { Redaction(rect: $0, style: maskStyle, isSuggested: true) })
        AppState.trackEvent("redaction_applied", properties: ["source": "ocr_field"])
    }

    /// Covers unmasked rects across one or more pages as a single undoable step.
    func protectByPage(_ rectsByPage: [Int: [CGRect]]) {
        guard !isReadOnly else { return }
        persistCurrentPageState()
        var didAdd = false
        for (page, rects) in rectsByPage where !rects.isEmpty {
            let current = doc.redactions(for: page)
            let missing = rects.filter { !AutoRedactions.hides($0, by: current) }
            guard !missing.isEmpty else { continue }
            doc.setRedactions(current + missing.map { Redaction(rect: $0, style: maskStyle, isSuggested: true) }, for: page)
            didAdd = true
        }
        guard didAdd else { return }
        redactions = doc.redactions(for: currentPage)
        commitCurrentStateToHistory()
        AppState.trackEvent("redaction_applied", properties: ["source": "export_preflight"])
    }

    func isCovered(_ rect: CGRect, page: Int) -> Bool {
        AutoRedactions.isCovered(rect, by: page == currentPage ? redactions : doc.redactions(for: page))
    }

    /// Covers text found on any page as a single step.
    func cover(_ matches: [TextMatch]) {
        guard !isReadOnly, !matches.isEmpty else { return }
        persistCurrentPageState()
        for (page, found) in Dictionary(grouping: matches, by: \.page) {
            let missing = found.filter { !isCovered($0.rect, page: page) }
            doc.setRedactions(
                doc.redactions(for: page) + missing.map { Redaction(rect: $0.rect, style: maskStyle) }, for: page)
        }
        redactions = doc.redactions(for: currentPage)
        commitCurrentStateToHistory()
        AppState.trackEvent("redaction_applied", properties: ["source": "text_search"])
    }

    /// Reads every page as it looks now, crop and turns included, so boxes match the masks.
    /// Cached in memory per geometry fingerprint so reopening Search & Cover is instant.
    func readTextForSearch(progress: (Int) -> Void) async -> (lines: [SearchableLine], unreadPages: Int) {
        let fingerprint = currentRedactionGeometryFingerprint
        if cachedSearchFingerprint == fingerprint, let cachedSearchResult {
            return cachedSearchResult
        }
        let files = doc.pageFileNames.flatMap { $0.isEmpty ? nil : $0 } ?? [doc.imageFileName].compactMap { $0 }
        let adjustment = storedAdjustment(for: imageAdjustment)
        var lines: [SearchableLine] = []
        var unread = files.isEmpty ? pageCount : 0
        for (page, file) in files.enumerated() {
            guard !Task.isCancelled else { break }
            progress(page)
            guard let image = await ImagePreviewCache.shared.image(
                for: file,
                isVaulted: doc.isVaulted,
                adjustment: adjustment
            ) else { unread += 1; continue }
            guard let found = await OCRService.readWords(in: image) else { unread += 1; continue }
            lines += found.map { SearchableLine(page: page, words: $0) }
        }
        if !Task.isCancelled && unread == 0 {
            cachedSearchFingerprint = fingerprint
            cachedSearchResult = (lines, unread)
        }
        return (lines, unread)
    }

    /// Removes the masks made for these rects. A much larger mask drawn by hand stays.
    func unprotect(_ rects: [CGRect], text textRects: [CGRect]) {
        let remaining = redactions.filter { redaction in
            !zip(rects, textRects).contains { rect, text in
                AutoRedactions.hides(text, by: [redaction]) &&
                    redaction.rect.width * redaction.rect.height <= rect.width * rect.height * 3
            }
        }
        if remaining.count != redactions.count { push(remaining) }
    }

    /// Detection only ever replaces its own masks; the ones made by hand are kept.
    private func replaceSuggestions(with rects: [CGRect], style: MaskStyle) {
        push(Self.replacingSuggestions(in: redactions, with: rects, style: style))
    }

    private static func replacingSuggestions(
        in current: [Redaction], with rects: [CGRect], style: MaskStyle
    ) -> [Redaction] {
        let manual = current.filter { !$0.isSuggested }
        return manual + rects
            .filter { !AutoRedactions.isCovered($0, by: manual) }
            .map { Redaction(rect: $0, style: style, isSuggested: true) }
    }

    private var isIdentityTemplate: Bool { doc.kind != .photo && doc.kind != .genericID }

    private var currentPageFaceRects: [CGRect] { faceRects(currentPage) }

    private func faceRects(_ page: Int) -> [CGRect] {
        faceSuggestions(page).map {
            OCRService.protectiveFaceMaskRect(around: $0.boundingRect, rollDegrees: $0.rollDegrees)
        }
    }

    func applyAutoDetect() {
        var rects = AutoRedactions.detectedRects(in: doc, page: currentPage)
        if isIdentityTemplate { rects += currentPageFaceRects }
        guard !rects.isEmpty else {
            notice = LanguageManager.shared.editor("editor_mode_nothing_found")
            return
        }
        replaceSuggestions(with: rects, style: maskStyle)
        AppState.trackEvent("redaction_applied", properties: [
            "source": "auto_detect",
            "count": String(rects.count)
        ])
    }

    @discardableResult
    func applyMode(_ mode: RedactionMode) -> Bool {
        guard PremiumManager.shared.canUseMode(mode) else {
            PremiumManager.recordFeatureGate(.professionalModes, trigger: .manual)
            return false
        }

        if activeMode == mode {
            replaceSuggestions(with: [], style: maskStyle)
            activeMode = nil
            return true
        }

        let evidence = doc.fields.ocrPageEvidence?.first { $0.pageIndex == currentPage }
        var rects = evidence.map { AutoRedactions.ocrModeRects(for: mode, pageEvidence: $0) }
            ?? (currentPage == 0 ? AutoRedactions.ocrPrecisionModeRects(for: mode, fields: doc.fields) : [])
        if !rects.isEmpty, mode == .rental, isIdentityTemplate { rects += currentPageFaceRects }

        // Identity documents without text evidence fall back to their calibrated template.
        if rects.isEmpty, currentPage == 0, isIdentityTemplate {
            var suggested = AutoRedactions.suggested(for: doc.kind, style: maskStyle)
            switch mode {
            case .rental:
                // Rental: hide photo + all PII except name
                suggested = suggested.filter { r in
                    r.rect.width >= 0.9 || r.rect.width <= 0.25 || r.rect.origin.y > 0.75
                }
            case .travel:
                // Travel: hide passport number and MRZ, keep name/photo
                suggested = suggested.filter { r in
                    r.rect.width >= 0.9 || (r.rect.origin.y > 0.55 && r.rect.width > 0.18)
                }
            case .job:
                // Job: hide DOB, address, doc number; keep name
                suggested = suggested.filter { r in
                    r.rect.origin.y > 0.58 && r.rect.origin.y < 0.86
                }
            case .verify:
                // Verify: only hide doc number + MRZ, show everything else
                suggested = suggested.filter { r in
                    r.rect.origin.y > 0.72 || r.rect.width >= 0.9
                }
            case .legal:
                // Legal: hide DOB, address, document number, signature area
                suggested = suggested.filter { r in
                    r.rect.origin.y > 0.52 && r.rect.origin.y < 0.92
                }
            case .health:
                // Health: hide DOB, nationality, document number, MRZ
                suggested = suggested.filter { r in
                    (r.rect.origin.y > 0.45 && r.rect.origin.y < 0.78) || r.rect.width >= 0.9
                }
            case .banking:
                // Banking: hide everything except name — maximally protective
                suggested = suggested.filter { r in
                    r.rect.origin.y > 0.38
                }
            }
            rects = suggested.map(\.rect)
        }

        guard !rects.isEmpty else {
            notice = LanguageManager.shared.editor("editor_mode_nothing_found")
            return true
        }
        replaceSuggestions(with: rects, style: maskStyle)

        AppState.trackEvent("redaction_applied", properties: [
            "source": "mode",
            "mode": mode.rawValue
        ])
        activeMode = mode
        return true
    }

    /// Starts a copy for someone else: masks made by hand stay, the rest is redone for the new purpose
    /// and every page has to be looked at before exporting.
    func prepareNewCopy(_ request: NewCopyRequest, lang: AppLanguage) async {
        guard !isReadOnly, request.documentID == doc.id else { return }
        // Required before anything else, so a copy cannot leave while its pages are still being read.
        doc.batchReviewPendingPageIndices = Array(0..<max(pageCount, 1))
        bootstrapOCRSuggestionsIfNeeded()
        bootstrapFaceSuggestionsIfNeeded()
        await ocrBootstrapTask?.value
        await faceBootstrapTask?.value
        guard !Task.isCancelled else { return }

        persistCurrentPageState()
        for page in 0..<max(pageCount, 1) {
            doc.setRedactions(doc.redactions(for: page).filter { !$0.isSuggested }, for: page)
        }
        redactions = doc.redactions(for: currentPage)
        let purpose = request.preset.copyPurpose(lang: lang)
        let today = Date().formatted(
            Date.FormatStyle(date: .numeric).locale(Locale(identifier: lang.rawValue)))
        applyPreset(request.preset, lang: lang, mark: WatermarkConfigView.phrase(
            recipient: request.recipient, purpose: purpose, date: today
        ).map {
            Watermark(
                text: $0, opacity: 0.28, recipient: request.recipient.isEmpty ? nil : request.recipient,
                purpose: purpose, includesDate: true)
        })
        doc.batchSuggestionPageIndices = doc.pageRedactions
            .filter { $0.redactions.contains(where: \.isSuggested) }.map(\.pageIndex)
    }

    /// Covers what the preset promises on every page, watermark included, as a single step.
    func applyPreset(_ preset: RedactionPreset, lang: AppLanguage, mark: Watermark? = nil) {
        guard !isReadOnly else { return }
        let customProfile = preset == .custom ? ProtectionProfileStore.load() : nil
        let maskedEntities = customProfile?.maskedEntities ?? preset.maskedEntities
        let style = customProfile?.maskStyle ?? maskStyle
        preferredExportFormat = customProfile?.preferredOutputFormat

        persistCurrentPageState()
        var coversAnything = false
        var missesPhoto = preset.masksPhoto
        var missesSignature = preset.masksSignature
        for page in 0..<max(pageCount, 1) {
            let evidence = pageEvidence(page)
            var rects = (evidence.map(AutoRedactions.detectedItems(in:)) ?? [])
                .filter { maskedEntities.contains($0.kind) }
                .flatMap(\.rects)
            if rects.isEmpty, preset != .custom, page == 0, isIdentityTemplate, evidence?.entities.isEmpty != false {
                // The template already includes the photo.
                rects = AutoRedactions.suggested(for: doc.kind).map(\.rect)
                missesPhoto = false
            }
            if preset.masksPhoto {
                let faces = faceRects(page)
                if !faces.isEmpty { missesPhoto = false }
                rects += faces
            }
            if preset.masksSignature {
                let signatures = signatureRects(page)
                if !signatures.isEmpty { missesSignature = false }
                rects += signatures
            }
            guard !rects.isEmpty else { continue }
            coversAnything = true
            doc.setRedactions(
                Self.replacingSuggestions(in: doc.redactions(for: page), with: rects, style: style), for: page)
        }
        redactions = doc.redactions(for: currentPage)

        if let mark {
            watermark = mark
        } else if customProfile?.shouldApplyWatermark ?? true {
            let configuredText = customProfile?.watermarkText?.trimmingCharacters(in: .whitespacesAndNewlines)
            let text = configuredText.flatMap { $0.isEmpty ? nil : $0 }
                ?? preset.defaultWatermarkText(lang: lang)
            watermark = Watermark(text: text, opacity: 0.28, isRepeating: true, colorHex: "000000")
        } else {
            watermark = nil
        }
        commitCurrentStateToHistory()

        let strings = LanguageManager.shared
        notice = nil
        if !coversAnything {
            notice = strings.editor("editor_preset_nothing_found")
        } else if missesPhoto, missesSignature {
            notice = strings.editor("editor_preset_missing_photo_and_signature")
        } else if missesPhoto {
            notice = strings.editor("editor_preset_missing_photo")
        } else if missesSignature {
            notice = strings.editor("editor_preset_missing_signature")
        }

        AppState.trackEvent("preset_applied", properties: [
            "preset": preset.rawValue
        ])
    }

    // MARK: - Image adjustment

    func updateAdjustment(_ adjustment: ImageAdjustment, deferGeometryReview: Bool = false) {
        let nextAdjustment = sanitizedAdjustment(adjustment)
        let geometryChanged = deferGeometryReview
            ? false
            : requirePageReviewIfGeometryChanged(from: imageAdjustment, to: nextAdjustment)
        imageAdjustment = nextAdjustment
        persistCurrentPageState()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    func commitAdjustment(_ previous: ImageAdjustment) {
        let geometryChanged = requirePageReviewIfGeometryChanged(from: previous, to: imageAdjustment)
        commitCurrentStateToHistory()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    func resetAdjustment() {
        let geometryChanged = requirePageReviewIfGeometryChanged(from: imageAdjustment, to: .default)
        imageAdjustment = .default
        commitCurrentStateToHistory()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    func rotateImage90CW() {
        var adj = imageAdjustment
        adj.rotation = ((adj.rotation + 90).truncatingRemainder(dividingBy: 360))
        let geometryChanged = requirePageReviewIfGeometryChanged(from: imageAdjustment, to: adj)
        imageAdjustment = adj
        commitCurrentStateToHistory()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    func flipImageHorizontal() {
        var adj = imageAdjustment
        adj.flipHorizontal.toggle()
        let geometryChanged = requirePageReviewIfGeometryChanged(from: imageAdjustment, to: adj)
        imageAdjustment = adj
        commitCurrentStateToHistory()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    func flipImageVertical() {
        var adj = imageAdjustment
        adj.flipVertical.toggle()
        let geometryChanged = requirePageReviewIfGeometryChanged(from: imageAdjustment, to: adj)
        imageAdjustment = adj
        commitCurrentStateToHistory()
        if geometryChanged {
            bootstrapOCRSuggestionsIfNeeded()
            bootstrapFaceSuggestionsIfNeeded()
        }
    }

    @discardableResult
    private func requirePageReviewIfGeometryChanged(from old: ImageAdjustment, to new: ImageAdjustment) -> Bool {
        guard RedactionReviewGate.requiresReview(
            from: storedAdjustment(for: old),
            to: storedAdjustment(for: new)
        ) else { return false }
        doc.batchReviewPendingPageIndices = RedactionReviewGate.pendingPageIndices(
            existing: doc.batchReviewPendingPageIndices,
            pageCount: pageCount
        )
        doc.redactionGeometryReviewPendingFingerprint = RedactionReviewGate.fingerprint(
            pageTransforms: doc.pageTransforms,
            imageAdjustment: storedAdjustment(for: new),
            rasterBackedTypedDocument: doc.usesRasterBackedTypedDocumentCoordinates
        )
        doc.fields.ocrPageEvidence = nil
        doc.fields.ocrPageTexts = nil
        doc.fields.ocrFullText = nil
        doc.fields.ocrBoundingTexts = nil
        doc.fields.ocrBoundingRects = nil
        doc.fields.ocrFaceSuggestions = nil
        doc.fields.ocrFaceSuggestionsRevision = nil
        doc.fields.ocrDismissedFaceSuggestionIDs = nil
        ocrBootstrapTask?.cancel()
        ocrBootstrapRequestID = nil
        isAnalyzingOCRSuggestions = false
        faceBootstrapTask?.cancel()
        cachedSearchFingerprint = nil
        cachedSearchResult = nil
        needsGeometryReviewPersistence = true
        return true
    }

    private var currentRedactionGeometryFingerprint: String {
        RedactionReviewGate.fingerprint(
            pageTransforms: doc.pageTransforms,
            imageAdjustment: storedAdjustment(for: imageAdjustment),
            rasterBackedTypedDocument: doc.usesRasterBackedTypedDocumentCoordinates
        )
    }

    private func storedAdjustment(for adjustment: ImageAdjustment) -> ImageAdjustmentStore? {
        guard !adjustment.isDefault else { return nil }
        return ImageAdjustmentStore(
            brightness: adjustment.brightness,
            contrast: adjustment.contrast,
            saturation: adjustment.saturation,
            sharpness: adjustment.sharpness,
            rotation: adjustment.rotation,
            flipHorizontal: adjustment.flipHorizontal,
            flipVertical: adjustment.flipVertical,
            cropLeft: adjustment.cropLeft,
            cropRight: adjustment.cropRight,
            cropTop: adjustment.cropTop,
            cropBottom: adjustment.cropBottom
        )
    }

    private func sanitizedAdjustment(_ adjustment: ImageAdjustment) -> ImageAdjustment {
        var sanitized = adjustment
        sanitized.cropLeft = max(0, min(0.45, sanitized.cropLeft))
        sanitized.cropRight = max(0, min(0.45, sanitized.cropRight))
        sanitized.cropTop = max(0, min(0.45, sanitized.cropTop))
        sanitized.cropBottom = max(0, min(0.45, sanitized.cropBottom))

        let horizontalCrop = sanitized.cropLeft + sanitized.cropRight
        if horizontalCrop > 0.9 {
            let scale = 0.9 / horizontalCrop
            sanitized.cropLeft *= scale
            sanitized.cropRight *= scale
        }

        let verticalCrop = sanitized.cropTop + sanitized.cropBottom
        if verticalCrop > 0.9 {
            let scale = 0.9 / verticalCrop
            sanitized.cropTop *= scale
            sanitized.cropBottom *= scale
        }

        return sanitized
    }

    // MARK: - Redaction drag & resize

    func beginRedactionTransform() {
        guard redactionTransformBaseline == nil else { return }
        redactionTransformBaseline = redactions
    }

    func commitRedactionTransform() {
        guard let baseline = redactionTransformBaseline else { return }
        redactionTransformBaseline = nil
        guard baseline != redactions else { return }
        commitCurrentStateToHistory()
    }

    func moveRedaction(id: UUID, by delta: CGSize, canvasSize: CGSize) {
        guard canvasSize.width > 0, canvasSize.height > 0 else { return }
        let dx = delta.width / canvasSize.width
        let dy = delta.height / canvasSize.height
        let updated = redactions.map { r -> Redaction in
            guard r.id == id else { return r }
            var moved = r
            let newX = max(0, min(1 - r.rect.width, r.rect.origin.x + dx))
            let newY = max(0, min(1 - r.rect.height, r.rect.origin.y + dy))
            moved.isSuggested = false
            moved.rect = CGRect(x: newX, y: newY, width: r.rect.width, height: r.rect.height)
            return moved
        }
        redactions = updated
    }

    func nudgeActiveRedaction(dx: CGFloat = 0, dy: CGFloat = 0, size: CGFloat = 0) {
        guard let id = activeRedactionID,
              let redaction = redactions.first(where: { $0.id == id }) else { return }
        var rect = redaction.rect
        rect.origin.x = max(0, min(1 - rect.width, rect.origin.x + dx))
        rect.origin.y = max(0, min(1 - rect.height, rect.origin.y + dy))
        rect.size.width = max(0.02, min(1 - rect.origin.x, rect.width + size))
        rect.size.height = max(0.02, min(1 - rect.origin.y, rect.height + size))
        beginRedactionTransform()
        resizeRedaction(id: id, newRect: rect)
        commitRedactionTransform()
    }

    func resizeRedaction(id: UUID, newRect: CGRect) {
        let safeRect = NormalizedDocumentGeometry.rect(newRect)
        let updated = redactions.map { r -> Redaction in
            guard r.id == id else { return r }
            var resized = r
            resized.isSuggested = false
            resized.rect = safeRect
            return resized
        }
        redactions = updated
    }

    func toggleField(_ box: FieldBox) {
        let existing = redactions.first { r in
            abs(r.rect.origin.x - box.rect.origin.x) < 0.01 &&
            abs(r.rect.origin.y - box.rect.origin.y) < 0.01
        }
        if let e = existing {
            push(redactions.filter { $0.id != e.id })
        } else {
            push(redactions + [Redaction(rect: box.rect, style: maskStyle)])
            AppState.trackEvent("redaction_applied", properties: ["source": "field_overlay"])
        }
    }

    func addRedaction(_ redaction: Redaction) {
        push(redactions + [redaction])
        AppState.trackEvent("redaction_applied", properties: ["source": "manual"])
    }

    /// Creates a reviewable starting mask when drawing by touch or pointer is
    /// unavailable. The user can then move, resize, or delete it with the
    /// accessibility actions exposed by `RedactionOverlay`.
    func addAccessibleMask() {
        let width: CGFloat = 0.24
        let height: CGFloat = 0.08
        let mask = Redaction(
            rect: CGRect(x: (1 - width) / 2, y: (1 - height) / 2, width: width, height: height),
            style: maskStyle
        )
        tool = .rect
        addRedaction(mask)
        activeRedactionID = mask.id
    }

    func updateRedaction(_ redaction: Redaction) {
        push(redactions.map { $0.id == redaction.id ? redaction : $0 })
    }

    func removeRedaction(id: UUID) {
        push(redactions.filter { $0.id != id })
        activeRedactionID = nil
    }

    /// One step to undo, however many masks there were.
    func removeAllRedactionsOnPage() {
        push([])
        activeRedactionID = nil
    }

    func changeStyle(of id: UUID, to style: MaskStyle) {
        push(redactions.map { r in
            guard r.id == id else { return r }
            var updated = r
            updated.style = style
            return updated
        })
    }

    func hasMasksWithDifferentStyle(than style: MaskStyle, onCurrentPageOnly: Bool = false) -> Bool {
        if onCurrentPageOnly {
            return redactions.contains { $0.style != style }
        }
        return doc.pageRedactions.contains { page in
            let list = page.pageIndex == currentPage ? redactions : page.redactions
            return list.contains { $0.style != style }
        } || redactions.contains { $0.style != style }
    }

    func hasOtherPageMasksWithDifferentStyle(than style: MaskStyle) -> Bool {
        pageCount > 1 && doc.pageRedactions.contains { page in
            page.pageIndex != currentPage && page.redactions.contains { $0.style != style }
        }
    }

    /// Updates existing masks on the current page (or across every page) to `style`
    /// as a single undoable step and sets `maskStyle` for future masks.
    func applyStyleToExistingRedactions(_ style: MaskStyle, allPages: Bool = false) {
        guard !isReadOnly else { return }
        maskStyle = style
        persistCurrentPageState()
        var didChange = false
        if allPages {
            for index in 0..<pageCount {
                let current = doc.redactions(for: index)
                guard current.contains(where: { $0.style != style }) else { continue }
                doc.setRedactions(current.map { r in
                    var updated = r
                    updated.style = style
                    return updated
                }, for: index)
                didChange = true
            }
        } else if redactions.contains(where: { $0.style != style }) {
            doc.setRedactions(redactions.map { r in
                var updated = r
                updated.style = style
                return updated
            }, for: currentPage)
            didChange = true
        }
        guard didChange else { return }
        redactions = doc.redactions(for: currentPage)
        commitCurrentStateToHistory()
        AppState.trackEvent("mask_style_applied_existing", properties: [
            "scope": allPages ? "all_pages" : "current_page",
            "style": style.rawValue,
        ])
    }

    /// Persists OCR-extracted fields (including bounding boxes) into the document.
    /// Called after the OCR sheet finishes analysis so mode-based masking works.
    func updateOCRFields(_ fields: DocumentFields) {
        ocrBootstrapTask?.cancel()
        ocrBootstrapRequestID = nil
        isAnalyzingOCRSuggestions = false
        var snapshot = doc
        var updatedFields = fields
        if updatedFields.ocrFaceSuggestions == nil {
            updatedFields.ocrFaceSuggestions = doc.fields.ocrFaceSuggestions
        }
        if updatedFields.ocrDismissedFaceSuggestionIDs == nil {
            updatedFields.ocrDismissedFaceSuggestionIDs = doc.fields.ocrDismissedFaceSuggestionIDs
        }
        snapshot.fields = updatedFields
        doc = snapshot
        baselineDoc.fields = updatedFields
    }

    /// Best-effort background OCR so the sensitive banner doesn't show 0 suggestions
    /// for photo/generic docs when fields are still empty.
    func bootstrapOCRSuggestionsIfNeeded() {
        guard !isAnalyzingOCRSuggestions else { return }
        let hasPageEvidence = !(doc.fields.ocrPageEvidence ?? []).isEmpty
        let hasBoxes = !(doc.fields.ocrBoundingTexts ?? []).isEmpty
        guard !hasPageEvidence && !hasBoxes else { return }
        let pageFileNames = doc.pageFileNames.flatMap { $0.isEmpty ? nil : $0 }
            ?? [doc.imageFileName].compactMap { $0 }
        guard !pageFileNames.isEmpty else { return }

        let documentID = doc.id
        let isVaulted = doc.isVaulted
        let adjustment = storedAdjustment(for: imageAdjustment)
        let geometryFingerprint = currentRedactionGeometryFingerprint
        let requestID = UUID()

        isAnalyzingOCRSuggestions = true
        ocrBootstrapTask?.cancel()
        ocrBootstrapRequestID = requestID
        ocrBootstrapTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch {
                await MainActor.run { self.finishOCRBootstrap(requestID: requestID) }
                return
            }

            var pageObs = Array(repeating: [OCRService.TextObservation](), count: pageFileNames.count)
            var loadedAtLeastOnePage = false
            for (pageIndex, fileName) in pageFileNames.enumerated() {
                guard !Task.isCancelled else {
                    await MainActor.run { self.finishOCRBootstrap(requestID: requestID) }
                    return
                }
                let stillCurrent = await MainActor.run {
                    self.doc.id == documentID &&
                    self.currentRedactionGeometryFingerprint == geometryFingerprint
                }
                guard stillCurrent else {
                    await MainActor.run { self.finishOCRBootstrap(requestID: requestID) }
                    return
                }
                guard let sourceImage = AppState.loadImage(fileName: fileName, isVaulted: isVaulted) else {
                    continue
                }
                loadedAtLeastOnePage = true
                let image = adjustment.flatMap {
                    ExportEngine.applyImageAdjustment(sourceImage, store: $0)
                } ?? sourceImage
                let pageResult = await OCRService.recognizeObservationsByPageAdaptive(in: [image])
                guard !Task.isCancelled else {
                    await MainActor.run { self.finishOCRBootstrap(requestID: requestID) }
                    return
                }
                pageObs[pageIndex] = pageResult.first ?? []
            }
            guard loadedAtLeastOnePage else {
                await MainActor.run { self.finishOCRBootstrap(requestID: requestID) }
                return
            }

            let pageLines = pageObs.map { $0.map(\.text) }
            let lines = pageLines.flatMap { $0 }
            let perPageFields = pageLines.map(OCRService.extractFields(from:))
            var fields = perPageFields.first ?? OCRService.extractFields(from: lines)
            fields.ocrPageEvidence = OCRService.buildPageEvidence(
                observations: pageObs,
                extractedFields: perPageFields
            )
            fields.ocrDocumentType = OCRService.detectDocumentType(from: lines).rawValue
            fields.ocrPageTexts = pageLines.map { $0.joined(separator: "\n") }
            fields.ocrFullText = fields.ocrPageTexts?.joined(separator: "\n\n")
            if let page0 = pageObs.first {
                fields.ocrBoundingTexts = page0.map(\.text)
                fields.ocrBoundingRects = page0.map(\.boundingRect)
            }

            let resolvedFields = fields
            await MainActor.run {
                guard self.ocrBootstrapRequestID == requestID,
                      !Task.isCancelled,
                      self.doc.id == documentID,
                      self.currentRedactionGeometryFingerprint == geometryFingerprint else {
                    self.finishOCRBootstrap(requestID: requestID)
                    return
                }
                var snapshot = self.doc
                var mergedFields = snapshot.fields
                mergedFields.documentNumber = mergedFields.documentNumber.isEmpty
                    ? resolvedFields.documentNumber
                    : mergedFields.documentNumber
                mergedFields.fullName = mergedFields.fullName.isEmpty ? resolvedFields.fullName : mergedFields.fullName
                mergedFields.dateOfBirth = mergedFields.dateOfBirth.isEmpty
                    ? resolvedFields.dateOfBirth
                    : mergedFields.dateOfBirth
                mergedFields.nationality = mergedFields.nationality.isEmpty
                    ? resolvedFields.nationality
                    : mergedFields.nationality
                mergedFields.expires = mergedFields.expires.isEmpty ? resolvedFields.expires : mergedFields.expires
                mergedFields.sex = mergedFields.sex.isEmpty ? resolvedFields.sex : mergedFields.sex
                mergedFields.address = mergedFields.address.isEmpty ? resolvedFields.address : mergedFields.address
                if mergedFields.supportNumber?.isEmpty != false { mergedFields.supportNumber = resolvedFields.supportNumber }
                if mergedFields.issued?.isEmpty != false { mergedFields.issued = resolvedFields.issued }
                if mergedFields.mrz?.isEmpty != false { mergedFields.mrz = resolvedFields.mrz }
                mergedFields.ocrPageEvidence = resolvedFields.ocrPageEvidence
                mergedFields.ocrBoundingTexts = resolvedFields.ocrBoundingTexts
                mergedFields.ocrBoundingRects = resolvedFields.ocrBoundingRects
                mergedFields.ocrPageTexts = resolvedFields.ocrPageTexts
                mergedFields.ocrFullText = resolvedFields.ocrFullText
                if mergedFields.ocrDocumentType == nil { mergedFields.ocrDocumentType = resolvedFields.ocrDocumentType }
                if mergedFields.ocrMRZValid == nil { mergedFields.ocrMRZValid = resolvedFields.ocrMRZValid }
                if mergedFields.ocrMRZFormat == nil { mergedFields.ocrMRZFormat = resolvedFields.ocrMRZFormat }
                if mergedFields.ocrFieldConfidence == nil { mergedFields.ocrFieldConfidence = resolvedFields.ocrFieldConfidence }
                if mergedFields.ocrDetectedCountry == nil { mergedFields.ocrDetectedCountry = resolvedFields.ocrDetectedCountry }
                if mergedFields.ocrRiskLevel == nil { mergedFields.ocrRiskLevel = resolvedFields.ocrRiskLevel }
                if mergedFields.ocrLowConfidenceFields == nil {
                    mergedFields.ocrLowConfidenceFields = resolvedFields.ocrLowConfidenceFields
                }
                snapshot.fields = mergedFields
                self.doc = snapshot
                // OCR bootstrap is automatic metadata enrichment, not a user edit.
                self.baselineDoc.fields = mergedFields

                self.finishOCRBootstrap(requestID: requestID)
            }
        }
    }

    private func finishOCRBootstrap(requestID: UUID) {
        guard ocrBootstrapRequestID == requestID else { return }
        ocrBootstrapRequestID = nil
        isAnalyzingOCRSuggestions = false
    }

    func bootstrapFaceSuggestionsIfNeeded() {
        let pageFileNames = OCRService.faceSuggestionPageFileNames(for: doc)
        guard !pageFileNames.isEmpty else { return }
        guard doc.fields.ocrFaceSuggestions == nil ||
                doc.fields.ocrFaceSuggestionsRevision != OCRService.faceSuggestionRevision else { return }
        if doc.fields.ocrFaceSuggestionsRevision != OCRService.faceSuggestionRevision {
            doc.fields.ocrFaceSuggestions = nil
            doc.fields.ocrFaceSuggestionsRevision = nil
            doc.fields.ocrDismissedFaceSuggestionIDs = nil
            baselineDoc.fields.ocrFaceSuggestions = nil
            baselineDoc.fields.ocrFaceSuggestionsRevision = nil
            baselineDoc.fields.ocrDismissedFaceSuggestionIDs = nil
        }
        let documentID = doc.id
        let isVaulted = doc.isVaulted
        let adjustment = storedAdjustment(for: imageAdjustment)
        let geometryFingerprint = currentRedactionGeometryFingerprint

        faceBootstrapTask?.cancel()
        faceBootstrapTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            var candidates: [OCRFaceSuggestion] = []
            for (pageIndex, fileName) in pageFileNames.enumerated() {
                guard !Task.isCancelled else { return }
                let isCurrent = await MainActor.run {
                    self.doc.id == documentID &&
                    self.currentRedactionGeometryFingerprint == geometryFingerprint
                }
                guard isCurrent else { return }
                guard let sourceImage = await MainActor.run(body: {
                    AppState.loadImage(fileName: fileName, isVaulted: isVaulted)
                }) else {
                    OCRService.logFaceDetectionFailure(
                        pageIndex: pageIndex,
                        reason: "The source page image could not be loaded."
                    )
                    return
                }
                let image = adjustment.flatMap {
                    ExportEngine.applyImageAdjustment(sourceImage, store: $0)
                } ?? sourceImage
                do {
                    candidates.append(contentsOf: try await OCRService.detectFaceSuggestions(
                        in: image,
                        pageIndex: pageIndex
                    ))
                } catch {
                    return
                }
            }
            guard !Task.isCancelled else { return }
            let suggestions = OCRService.deduplicatedFaceSuggestions(candidates)
            await MainActor.run {
                guard !Task.isCancelled,
                      self.doc.id == documentID,
                      self.currentRedactionGeometryFingerprint == geometryFingerprint else { return }
                var snapshot = self.doc
                snapshot.fields.ocrFaceSuggestions = suggestions
                snapshot.fields.ocrFaceSuggestionsRevision = OCRService.faceSuggestionRevision
                self.doc = snapshot
                self.baselineDoc.fields.ocrFaceSuggestions = suggestions
                self.baselineDoc.fields.ocrFaceSuggestionsRevision = OCRService.faceSuggestionRevision
            }
        }
    }

    // MARK: - Find All / Propagation

    /// Copies all redactions from the current page to every other page.
    /// Existing redactions on other pages are preserved — this only adds.
    func propagateCurrentPageToAllPages() {
        guard pageCount > 1, !redactions.isEmpty else { return }
        persistCurrentPageState()
        for pageIdx in 0..<pageCount {
            guard pageIdx != currentPage else { continue }
            let existing = doc.redactions(for: pageIdx)
            let existingRects = existing.map { $0.rect }
            let toAdd = redactions.filter { r in
                !existingRects.contains(where: { abs($0.origin.x - r.rect.origin.x) < 0.01 && abs($0.origin.y - r.rect.origin.y) < 0.01 })
            }.map { Redaction(rect: $0.rect, style: $0.style) }
            let merged = existing + toAdd
            doc.setRedactions(merged, for: pageIdx)
        }
        commitCurrentStateToHistory()
        AppState.trackEvent("redaction_applied", properties: ["source": "propagate_all_pages", "pages": String(pageCount)])
    }

    /// Applies the currently selected redaction (if any) to all pages at the same position.
    func propagateSelectedRedactionToAllPages() {
        guard let id = activeRedactionID,
              let red = redactions.first(where: { $0.id == id }),
              pageCount > 1 else { return }
        persistCurrentPageState()
        for pageIdx in 0..<pageCount {
            guard pageIdx != currentPage else { continue }
            var existing = doc.redactions(for: pageIdx)
            let alreadyExists = existing.contains {
                abs($0.rect.origin.x - red.rect.origin.x) < 0.01 &&
                abs($0.rect.origin.y - red.rect.origin.y) < 0.01
            }
            if !alreadyExists {
                existing.append(Redaction(rect: red.rect, style: red.style))
                doc.setRedactions(existing, for: pageIdx)
            }
        }
        commitCurrentStateToHistory()
        AppState.trackEvent("redaction_applied", properties: ["source": "propagate_selected", "pages": String(pageCount)])
    }

    /// Returns the count of pages (other than current) that contain a redaction at the same position as the selected one.
    func matchingPagesCount(for redactionID: UUID) -> Int {
        guard let red = redactions.first(where: { $0.id == redactionID }) else { return 0 }
        var count = 0
        for pageIdx in 0..<pageCount {
            guard pageIdx != currentPage else { continue }
            let existing = doc.redactions(for: pageIdx)
            if existing.contains(where: {
                abs($0.rect.origin.x - red.rect.origin.x) < 0.01 &&
                abs($0.rect.origin.y - red.rect.origin.y) < 0.01
            }) { count += 1 }
        }
        return count
    }

    func toggleWatermark(text: String) {
        if watermark != nil {
            watermark = nil
        } else {
            watermark = Watermark(text: text, opacity: 0.18, isRepeating: true)
        }
        commitCurrentStateToHistory()
    }

    func setWatermark(_ watermark: Watermark?) {
        self.watermark = watermark
        commitCurrentStateToHistory()
    }

    /// The saved document plus what has been read from it since.
    var readingSnapshot: DocumentItem {
        var snapshot = baselineDoc
        snapshot.fields = doc.fields
        return snapshot
    }

    func markReadingSaved() { baselineDoc.fields = doc.fields }

    func markSaved() {
        persistCurrentPageState()
        baselineDoc = doc
        needsGeometryReviewPersistence = false
    }

    func adoptSavedDocument(_ document: DocumentItem) {
        ocrBootstrapTask?.cancel()
        ocrBootstrapRequestID = nil
        isAnalyzingOCRSuggestions = false
        faceBootstrapTask?.cancel()
        doc = document
        currentPage = min(currentPage, max(0, document.pageCount - 1))
        redactions = document.redactions(for: currentPage)
        watermark = document.watermark
        imageAdjustment = .default
        baselineDoc = document

        history = [currentSnapshot]
        historyIdx = 0
        if document.fields.ocrPageEvidence?.isEmpty != false,
           (document.fields.ocrBoundingTexts ?? []).isEmpty {
            bootstrapOCRSuggestionsIfNeeded()
        }
        if document.fields.ocrFaceSuggestions == nil { bootstrapFaceSuggestionsIfNeeded() }
    }

    private static func pendingRects(in doc: DocumentItem, page: Int, redactions: [Redaction]) -> [CGRect] {
        AutoRedactions.detectedRects(in: doc, page: page)
            .filter { !AutoRedactions.isCovered($0, by: redactions) }
    }

    private func normalizedSignature(for source: DocumentItem) -> String {
        var snapshot = source
        // Derived count and empty pages differ between files without being edits.
        snapshot.redactionCount = 0
        snapshot.pageRedactions = source.pageRedactions
            .filter { !$0.redactions.isEmpty }
            .sorted { $0.pageIndex < $1.pageIndex }
        // Date/title/category changes are not editor changes for "Guardar".
        snapshot.date = baselineDoc.date
        snapshot.title = baselineDoc.title
        snapshot.category = baselineDoc.category
        snapshot.customCategoryID = baselineDoc.customCategoryID
        // OCR metadata enrichment should not mark the document as "unsaved edit".
        snapshot.fields = baselineDoc.fields
        snapshot.viewedPageIndices = baselineDoc.viewedPageIndices
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = (try? encoder.encode(snapshot)) ?? Data()
        return data.base64EncodedString()
    }

    private func watermarkSignature(_ watermark: Watermark?) -> String {
        guard let watermark else { return "nil" }
        let data = (try? JSONEncoder().encode(watermark)) ?? Data()
        return data.base64EncodedString()
    }

    private func persistCurrentPageState() {
        guard !isReadOnly else { return }
        var snapshot = doc
        snapshot.setRedactions(redactions, for: currentPage)
        snapshot.watermark = watermark
        snapshot.imageAdjustment = storedAdjustment(for: imageAdjustment)
        doc = snapshot
    }
}
