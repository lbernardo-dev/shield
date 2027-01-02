import SwiftUI

// MARK: - DocumentCanvas

struct DocumentCanvas: View {
  @ObservedObject var vm: EditorViewModel
  let canvasSize: CGSize
  var effectiveZoom: CGFloat = 1.0
  var localSearchOccurrences: [LocalSearchOccurrence] = []
  /// Outlines what detection found and is still visible. One tap covers it.
  var showsFindings = false
  /// Preloaded full-resolution page image so the canvas and precision loupe render instantly at 120 Hz.
  var preloadedImage: UIImage? = nil
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
  @State private var dragFocalPoint: CGPoint? = nil
  /// Masks being laid down right now. Any other mask is drawn at once.
  @State private var arriving: [UUID] = []

  var body: some View {
    ZStack {
      // Base layer: Original Clean Document (when Split-View is active)
      if vm.isSplitViewActive {
        DocumentView(
          kind: vm.doc.kind,
          size: canvasSize,
          fields: vm.doc.fields,
          redactions: [],
          watermark: nil,
          showFieldOverlays: false,
          imageFileName: vm.currentImageFileName,
          isVaulted: vm.doc.isVaulted,
          imageAdjustment: vm.doc.imageAdjustment,
          preloadedImage: preloadedImage
        )
        .allowsHitTesting(false)
      }

      // Document render — no hit testing so the canvas gestures fire
      DocumentView(
        kind: vm.doc.kind,
        size: canvasSize,
        fields: vm.doc.fields,
        redactions: vm.isPeekingOriginal ? [] : vm.redactions.filter { !arriving.contains($0.id) },
        watermark: vm.isPeekingOriginal ? nil : vm.watermark,
        imageFileName: vm.currentImageFileName,
        isVaulted: vm.doc.isVaulted,
        imageAdjustment: vm.doc.imageAdjustment,
        preloadedImage: preloadedImage
      )
      .allowsHitTesting(false)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(LanguageManager.shared.editor("editor_protected_document_preview"))
      .accessibilityIdentifier("editor.document.preview")
      .accessibilityAddTraits(.isImage)
      .mask(alignment: .trailing) {
        if vm.isSplitViewActive {
          Rectangle()
            .frame(width: max(0, canvasSize.width * (1.0 - vm.splitViewPosition)))
        } else {
          Rectangle()
        }
      }

      if !vm.isPeekingOriginal {
        ForEach(vm.redactions.filter { arriving.contains($0.id) }) { redaction in
          MaskTape(
            style: redaction.style, rect: scaledRect(redaction.rect),
            delay: MaskTape.delay(arriving.firstIndex(of: redaction.id) ?? 0))
        }
      }

      // Drawing preview
      if let dr = vm.drawingRect, !vm.isPeekingOriginal {
        let s = scaledRect(dr)
        Rectangle()
          .fill(ShieldTheme.selection(scheme).opacity(0.18))
          .overlay(
            Rectangle().stroke(Color.black.opacity(0.38), lineWidth: 2.5)
          )
          .overlay(
            Rectangle().stroke(
              ShieldTheme.selection(scheme),
              style: StrokeStyle(lineWidth: 1.5, dash: [5, 3])
            )
          )
          .frame(width: s.width, height: s.height)
          .position(x: s.midX, y: s.midY)
          .allowsHitTesting(false)
      }

      if showsFindings && !vm.isPeekingOriginal && !vm.isSplitViewActive {
        ForEach(vm.fieldBoxes.filter { !vm.isProtected([$0.textRect]) }) { box in
          FieldOverlay(box: box, vm: vm, canvasSize: canvasSize)
        }
      }

      if !vm.isPeekingOriginal {
        ForEach(Array(localSearchOccurrences.enumerated()), id: \.element.id) { index, occurrence in
          if let rect = occurrence.boundingRect {
            let searchRect = scaledRect(rect)
            RoundedRectangle(cornerRadius: 4)
              .stroke(
                ShieldTheme.selection(scheme), style: StrokeStyle(lineWidth: 2, dash: [5, 3])
              )
              .frame(width: searchRect.width, height: searchRect.height)
              .overlay(alignment: .topLeading) {
                Text("\(index + 1)")
                  .font(.system(size: 10, weight: .bold, design: .rounded))
                  .foregroundStyle(ShieldTheme.onHighlight)
                  .padding(.horizontal, 5)
                  .padding(.vertical, 2)
                  .background(ShieldTheme.selection(scheme), in: Capsule())
                  .offset(y: -16)
              }
              .position(x: searchRect.midX, y: searchRect.midY)
              .allowsHitTesting(false)
              .accessibilityLabel(
                occurrence.confidence.map { confidence in
                  LanguageManager.shared.home(
                    "home_search_occurrence_accessibility",
                    index + 1,
                    Int(confidence * 100)
                  )
                }
                  ?? LanguageManager.shared.home(
                    "home_search_occurrence_accessibility_no_confidence",
                    index + 1
                  )
              )
          }
        }
      }

      if !vm.isPeekingOriginal {
        ForEach(Array(vm.currentPageFaceSuggestions.enumerated()), id: \.element.id) {
          index, suggestion in
          if !vm.isFaceSuggestionProtected(suggestion) {
            let faceRect = scaledRect(
              OCRService.protectiveFaceMaskRect(
                around: suggestion.boundingRect,
                rollDegrees: suggestion.rollDegrees
              ))
            RoundedRectangle(cornerRadius: 6)
              .stroke(ShieldTheme.warning, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
              .frame(width: faceRect.width, height: faceRect.height)
              .overlay(alignment: .topLeading) {
                Image(systemName: "face.smiling")
                  .font(.system(size: 10, weight: .bold))
                  .foregroundStyle(ShieldTheme.onHighlight)
                  .padding(4)
                  .background(ShieldTheme.warningFill, in: Circle())
                  .offset(x: -7, y: -8)
              }
              .contentShape(.rect)
              .onTapGesture { vm.acceptFaceSuggestion(suggestion) }
              .position(x: faceRect.midX, y: faceRect.midY)
              .accessibilityAddTraits(.isButton)
              .accessibilityAction { vm.acceptFaceSuggestion(suggestion) }
              .accessibilityLabel(
                LanguageManager.shared.editor(
                  "editor_face_suggestion_accessibility",
                  index + 1,
                  Int(suggestion.confidence * 100)
                )
              )
          }
        }
      }

      // Redaction overlays
      if !vm.isPeekingOriginal {
        ForEach(vm.redactions) { redaction in
          RedactionOverlay(
            redaction: redaction,
            isActive: vm.activeRedactionID == redaction.id,
            canvasSize: canvasSize,
            effectiveZoom: effectiveZoom,
            vm: vm
          )
        }
        .mask(alignment: .trailing) {
          if vm.isSplitViewActive {
            Rectangle()
              .frame(width: max(0, canvasSize.width * (1.0 - vm.splitViewPosition)))
          } else {
            Rectangle()
          }
        }
      }

      // Split View Interactive Divider
      if vm.isSplitViewActive {
        SplitViewDividerOverlay(
          canvasSize: canvasSize,
          position: $vm.splitViewPosition,
          scheme: scheme
        )
        .zIndex(150)
      }

      // Precision Loupe (magnifies underlying text 2.0x when drawing)
      if let focal = dragFocalPoint, !vm.isPeekingOriginal {
        PrecisionLoupeView(
          focalPoint: focal,
          canvasSize: canvasSize,
          doc: vm.doc,
          currentImageFileName: vm.currentImageFileName,
          redactions: vm.redactions,
          preloadedImage: preloadedImage,
          scheme: scheme
        )
        .zIndex(200)
      }
    }
    .frame(width: canvasSize.width, height: canvasSize.height)
    .onChange(of: PageMasks(page: vm.currentPage, ids: vm.redactions.map(\.id))) { old, new in
      let added = vm.redactions
        .filter { !old.ids.contains($0.id) && $0.style != .blurStrong && $0.style != .blurSoft }
        .map(\.id)
      guard old.page == new.page, !added.isEmpty, !reduceMotion, !reduceDecorativeEffects,
        !vm.isSplitViewActive
      else { return }
      arriving += added
      Task {
        try? await Task.sleep(for: .seconds(MaskTape.duration + MaskTape.delay(added.count)))
        arriving.removeAll { added.contains($0) }
      }
    }
    .contentShape(Rectangle())
    .gesture(
      DragGesture(minimumDistance: 4, coordinateSpace: .local)
        .onChanged { value in
          guard vm.tool == .rect,
            !vm.isDraggingRedaction,
            !vm.isResizingRedaction
          else { return }
          AppState.markUserActivity()
          let pt = norm(value.location)
          if vm.drawingStart == nil {
            vm.beginDraw(at: norm(value.startLocation))
          }
          vm.updateDraw(to: pt)
          dragFocalPoint = value.location
        }
        .onEnded { _ in
          guard vm.tool == .rect,
            !vm.isDraggingRedaction,
            !vm.isResizingRedaction
          else { return }
          vm.endDraw()
          dragFocalPoint = nil
        }
    )
    .simultaneousGesture(
      TapGesture().onEnded {
        AppState.markUserActivity()
        if !vm.isDraggingRedaction && !vm.isResizingRedaction {
          vm.activeRedactionID = nil
        }
      }
    )
    .accessibilityElement(children: .contain)
    .accessibilityLabel(LanguageManager.shared.editor("editor_canvas_accessibility_label"))
    .accessibilityAction(named: Text(LanguageManager.shared.editor("editor_mask_add_center_action"))) {
      vm.addRedaction(
        Redaction(
          rect: CGRect(x: 0.20, y: 0.35, width: 0.60, height: 0.12),
          style: vm.maskStyle
        )
      )
      if ShieldHaptics.isEnabled { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    }
  }

  func scaledRect(_ r: CGRect) -> CGRect {
    DocumentCoordinateTransform.canonicalToViewport(rect: r, in: canvasSize)
  }

  func norm(_ pt: CGPoint) -> CGPoint {
    DocumentCoordinateTransform.viewportToCanonical(point: pt, in: canvasSize)
  }
}

// MARK: - MaskTape

private struct PageMasks: Equatable {
  let page: Int
  let ids: [UUID]
}

/// A new mask goes on like tape, from left to right. Only on screen: the exported copy never reads this.
private struct MaskTape: View {
  static let duration = 0.24
  static func delay(_ index: Int) -> Double { min(0.28, Double(index) * 0.04) }

  let style: MaskStyle
  let rect: CGRect
  let delay: Double
  @State private var isLaid = false

  var body: some View {
    Canvas { context, size in
      drawMask(context: &context, rect: CGRect(origin: .zero, size: size), style: style)
    }
    .frame(width: rect.width, height: rect.height)
    .mask { Rectangle().scaleEffect(x: isLaid ? 1 : 0, anchor: .leading) }
    .position(x: rect.midX, y: rect.midY)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
    .onAppear { withAnimation(.easeOut(duration: Self.duration).delay(delay)) { isLaid = true } }
  }
}

// MARK: - FieldOverlay

extension FieldBox {
  var localizedLabel: String {
    let key: String
    switch label {
    case "Surname 1": key = "model_label_surname1"
    case "Surname 2": key = "model_label_surname2"
    case "Surname", "Apellido(s)": key = "model_label_surname"
    case "Given names", "Names", "Nombre(s)": key = "model_label_given_names"
    case "Name": key = "model_label_given_name"
    case "Passport №": key = "model_label_passport_no"
    case "Doc №", "Codice fiscale", "Driver №": key = "model_label_doc_number"
    case "DOB", "Nacimiento", "Nascita": key = "model_label_dob"
    case "Expires", "Vence", "Scadenza": key = "model_label_expires"
    case "Nationality": key = "model_label_nationality"
    case "Address": key = "model_field_address"
    case "Issued": key = "model_label_uk_issued"
    case "Cognome": key = "model_label_ita_surname"
    case "Nome": key = "model_label_ita_name"
    case "Photo", "Foto": key = "model_label_photo"
    case "MRZ": key = "model_label_mrz"
    default: return label
    }
    return LanguageManager.shared.model(key)
  }
}

private struct FieldOverlay: View {
  let box: FieldBox
  @ObservedObject var vm: EditorViewModel
  let canvasSize: CGSize
  @Environment(\.colorScheme) private var scheme

  private var sr: CGRect {
    DocumentCoordinateTransform.canonicalToViewport(rect: box.rect, in: canvasSize)
  }
  var body: some View {
    RoundedRectangle(cornerRadius: 3)
      .fill(ShieldTheme.sealRed.opacity(0.08))
      .strokeBorder(ShieldTheme.sealRed, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
      .frame(width: sr.width + 6, height: sr.height + 4)
      .frame(minWidth: 44, minHeight: 28)
      .contentShape(.rect)
      .onTapGesture { vm.protect([box.rect]) }
      .position(x: sr.midX, y: sr.midY)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(box.localizedLabel)
      .accessibilityValue(LanguageManager.shared.editor("editor_finding_visible"))
      .accessibilityHint(LanguageManager.shared.editor("editor_field_toggle_hint"))
      .accessibilityAddTraits(.isButton)
      .accessibilityAction { vm.protect([box.rect]) }
  }
}

// MARK: - RedactionOverlay

private struct RedactionOverlay: View {
  let redaction: Redaction
  let isActive: Bool
  let canvasSize: CGSize
  let effectiveZoom: CGFloat
  @ObservedObject var vm: EditorViewModel
  @Environment(\.colorScheme) private var scheme

  // Start-of-gesture snapshots — prevents using live-updated redaction.rect as delta base
  @State private var moveStart: CGRect? = nil
  @State private var resizeNWStart: CGRect? = nil
  @State private var resizeNEStart: CGRect? = nil
  @State private var resizeSWStart: CGRect? = nil
  @State private var resizeSEStart: CGRect? = nil

  private var sr: CGRect {
    DocumentCoordinateTransform.canonicalToViewport(rect: redaction.rect, in: canvasSize)
  }

  private func handleMoveDrag(translation: CGSize) {
    AppState.markUserActivity()
    vm.isDraggingRedaction = true
    if moveStart == nil {
      moveStart = redaction.rect
      vm.beginRedactionTransform()
    }
    guard let start = moveStart else { return }
    let delta = DocumentCoordinateTransform.canonicalDelta(
      translation: translation,
      zoom: 1.0,
      canvasSize: canvasSize
    )
    let limitX: CGFloat = 1.0 - start.width
    let limitY: CGFloat = 1.0 - start.height
    let rawX: CGFloat = start.origin.x + delta.dx
    let rawY: CGFloat = start.origin.y + delta.dy
    let newX: CGFloat = max(0.0, min(limitX, rawX))
    let newY: CGFloat = max(0.0, min(limitY, rawY))
    let newRect = CGRect(x: newX, y: newY, width: start.width, height: start.height)
    vm.resizeRedaction(id: redaction.id, newRect: newRect)
  }

  private func handleMoveEnd() {
    vm.isDraggingRedaction = false
    moveStart = nil
    vm.commitRedactionTransform()
  }

  @ViewBuilder
  private func tapAndDragTarget(s: CGRect) -> some View {
    Rectangle()
      .fill(Color.clear)
      .frame(width: max(s.width, 36), height: max(s.height, 36))
      .contentShape(Rectangle())
      .onTapGesture {
        withAnimation(.easeInOut(duration: 0.15)) {
          vm.activeRedactionID = isActive ? nil : redaction.id
        }
      }
      .gesture(
        isActive
          ? DragGesture(minimumDistance: 2, coordinateSpace: .local)
            .onChanged { value in
              handleMoveDrag(translation: value.translation)
            }
            .onEnded { _ in
              handleMoveEnd()
            }
          : nil
      )
  }

  var body: some View {
    let s = sr
    ZStack {
      tapAndDragTarget(s: s)

      if isActive {
        // Selection border
        Rectangle()
          .stroke(ShieldTheme.selection(scheme), lineWidth: 2.5)
          .frame(width: s.width + 4, height: s.height + 4)
          .allowsHitTesting(false)

        // Delete button — top center-right
        Button {
          vm.removeRedaction(id: redaction.id)
        } label: {
          ZStack {
            Circle().fill(ShieldTheme.danger).frame(width: 24, height: 24)
            Circle().stroke(Color.white, lineWidth: 2).frame(width: 24, height: 24)
            Image(systemName: "xmark")
              .font(.system(size: 10, weight: .bold)).foregroundColor(.white)
          }
          .frame(width: 44, height: 44)
          .contentShape(Rectangle())
        }
        .offset(x: s.width / 2 + 14, y: -(s.height / 2 + 14))
        .accessibilityLabel(LanguageManager.shared.editor("editor_mask_delete"))
        .accessibilityHidden(true)

        // NW resize handle (Top-Left)
        ResizeHandle()
          .offset(x: -(s.width / 2), y: -(s.height / 2))
          .gesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .local)
              .onChanged { value in
                AppState.markUserActivity()
                vm.isResizingRedaction = true
                if resizeNWStart == nil {
                  resizeNWStart = redaction.rect
                  vm.beginRedactionTransform()
                }
                guard let start = resizeNWStart else { return }
                let delta = DocumentCoordinateTransform.canonicalDelta(
                  translation: value.translation,
                  zoom: 1.0,
                  canvasSize: canvasSize
                )
                let rawX = start.origin.x + delta.dx
                let rawY = start.origin.y + delta.dy
                let clampedX = min(start.maxX - 0.03, max(0, rawX))
                let clampedY = min(start.maxY - 0.03, max(0, rawY))
                let newW = start.maxX - clampedX
                let newH = start.maxY - clampedY
                vm.resizeRedaction(
                  id: redaction.id,
                  newRect: CGRect(x: clampedX, y: clampedY, width: newW, height: newH)
                )
              }
              .onEnded { _ in
                vm.isResizingRedaction = false
                resizeNWStart = nil
                vm.commitRedactionTransform()
              }
          )

        // NE resize handle (Top-Right)
        ResizeHandle()
          .offset(x: s.width / 2, y: -(s.height / 2))
          .gesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .local)
              .onChanged { value in
                AppState.markUserActivity()
                vm.isResizingRedaction = true
                if resizeNEStart == nil {
                  resizeNEStart = redaction.rect
                  vm.beginRedactionTransform()
                }
                guard let start = resizeNEStart else { return }
                let delta = DocumentCoordinateTransform.canonicalDelta(
                  translation: value.translation,
                  zoom: 1.0,
                  canvasSize: canvasSize
                )
                let rawY = start.origin.y + delta.dy
                let clampedY = min(start.maxY - 0.03, max(0, rawY))
                let newH = start.maxY - clampedY
                let newW = max(0.03, min(1 - start.origin.x, start.width + delta.dx))
                vm.resizeRedaction(
                  id: redaction.id,
                  newRect: CGRect(x: start.origin.x, y: clampedY, width: newW, height: newH)
                )
              }
              .onEnded { _ in
                vm.isResizingRedaction = false
                resizeNEStart = nil
                vm.commitRedactionTransform()
              }
          )

        // SW resize handle (Bottom-Left)
        ResizeHandle()
          .offset(x: -(s.width / 2), y: s.height / 2)
          .gesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .local)
              .onChanged { value in
                AppState.markUserActivity()
                vm.isResizingRedaction = true
                if resizeSWStart == nil {
                  resizeSWStart = redaction.rect
                  vm.beginRedactionTransform()
                }
                guard let start = resizeSWStart else { return }
                let delta = DocumentCoordinateTransform.canonicalDelta(
                  translation: value.translation,
                  zoom: 1.0,
                  canvasSize: canvasSize
                )
                let rawX = start.origin.x + delta.dx
                let clampedX = min(start.maxX - 0.03, max(0, rawX))
                let newW = start.maxX - clampedX
                let newH = max(0.03, min(1 - start.origin.y, start.height + delta.dy))
                vm.resizeRedaction(
                  id: redaction.id,
                  newRect: CGRect(x: clampedX, y: start.origin.y, width: newW, height: newH)
                )
              }
              .onEnded { _ in
                vm.isResizingRedaction = false
                resizeSWStart = nil
                vm.commitRedactionTransform()
              }
          )

        // SE resize handle (Bottom-Right)
        ResizeHandle()
          .offset(x: s.width / 2, y: s.height / 2)
          .gesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .local)
              .onChanged { value in
                AppState.markUserActivity()
                vm.isResizingRedaction = true
                if resizeSEStart == nil {
                  resizeSEStart = redaction.rect
                  vm.beginRedactionTransform()
                }
                guard let start = resizeSEStart else { return }
                let delta = DocumentCoordinateTransform.canonicalDelta(
                  translation: value.translation,
                  zoom: 1.0,
                  canvasSize: canvasSize
                )
                let newW = max(0.03, min(1 - start.origin.x, start.width + delta.dx))
                let newH = max(0.03, min(1 - start.origin.y, start.height + delta.dy))
                vm.resizeRedaction(
                  id: redaction.id,
                  newRect: CGRect(x: start.origin.x, y: start.origin.y, width: newW, height: newH)
                )
              }
              .onEnded { _ in
                vm.isResizingRedaction = false
                resizeSEStart = nil
                vm.commitRedactionTransform()
              }
          )
      }
    }
    .position(x: s.midX, y: s.midY)
    .animation(.easeInOut(duration: 0.12), value: isActive)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(LanguageManager.shared.editor("editor_mask_accessibility_label"))
    .accessibilityValue(
      LanguageManager.shared.editor(isActive ? "editor_mask_selected" : "editor_mask_not_selected")
    )
    .accessibilityHint(LanguageManager.shared.editor("editor_mask_accessibility_hint"))
    .accessibilityIdentifier("editor.mask.\(redaction.id.uuidString)")
    .accessibilityAddTraits(isActive ? .isSelected : [])
    .accessibilityAction {
      vm.activeRedactionID = isActive ? nil : redaction.id
    }
    .accessibilityActions {
      Button(LanguageManager.shared.editor("editor_mask_delete")) {
        vm.removeRedaction(id: redaction.id)
      }
      Button(LanguageManager.shared.editor("editor_mask_move_up")) {
        moveAccessibilityMask(dx: 0, dy: -0.02)
      }
      Button(LanguageManager.shared.editor("editor_mask_move_down")) {
        moveAccessibilityMask(dx: 0, dy: 0.02)
      }
      Button(LanguageManager.shared.editor("editor_mask_move_left")) {
        moveAccessibilityMask(dx: -0.02, dy: 0)
      }
      Button(LanguageManager.shared.editor("editor_mask_move_right")) {
        moveAccessibilityMask(dx: 0.02, dy: 0)
      }
    }
    .accessibilityAdjustableAction { direction in
      let delta: CGFloat = 0.02
      var rect = redaction.rect
      switch direction {
      case .increment:
        rect.size.width = min(1 - rect.origin.x, rect.width + delta)
        rect.size.height = min(1 - rect.origin.y, rect.height + delta)
      case .decrement:
        rect.size.width = max(0.04, rect.width - delta)
        rect.size.height = max(0.04, rect.height - delta)
      @unknown default:
        return
      }
      vm.beginRedactionTransform()
      vm.resizeRedaction(id: redaction.id, newRect: rect)
      vm.commitRedactionTransform()
    }
  }

  private func moveAccessibilityMask(dx: CGFloat, dy: CGFloat) {
    var rect = redaction.rect
    rect.origin.x = min(max(0, rect.origin.x + dx), 1 - rect.width)
    rect.origin.y = min(max(0, rect.origin.y + dy), 1 - rect.height)
    vm.beginRedactionTransform()
    vm.resizeRedaction(id: redaction.id, newRect: rect)
    vm.commitRedactionTransform()
  }
}

// MARK: - ResizeHandle

private struct ResizeHandle: View {
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    ZStack {
      Circle()
        .fill(Color.white)
        .frame(width: 18, height: 18)
        .shadow(color: .black.opacity(0.40), radius: 3, x: 0, y: 1)
      Circle()
        .stroke(ShieldTheme.selection(scheme), lineWidth: 3)
        .frame(width: 18, height: 18)
    }
    .frame(width: 44, height: 44)
    .contentShape(Rectangle())
    .accessibilityHidden(true)
  }
}

// MARK: - PrecisionLoupeView

struct PrecisionLoupeView: View {
  let focalPoint: CGPoint
  let canvasSize: CGSize
  let doc: DocumentItem
  let currentImageFileName: String?
  let redactions: [Redaction]
  var preloadedImage: UIImage? = nil
  let scheme: ColorScheme

  private let loupeDiameter: CGFloat = 96
  private let zoomFactor: CGFloat = 2.0

  private var clampedLoupeCenter: CGPoint {
    let halfD = loupeDiameter / 2
    let margin: CGFloat = 8
    let clampedX = min(
      max(focalPoint.x, halfD + margin), max(canvasSize.width - halfD - margin, halfD + margin))
    let yOffset: CGFloat = focalPoint.y < 85 ? 65 : -65
    let targetY = focalPoint.y + yOffset
    let clampedY = min(
      max(targetY, halfD + margin), max(canvasSize.height - halfD - margin, halfD + margin))
    return CGPoint(x: clampedX, y: clampedY)
  }

  /// Computes the post-scale offset that places `focalPoint` dead-center under
  /// the loupe crosshair when `DocumentView` is scaled about its center.
  static func contentOffset(
    for focalPoint: CGPoint,
    canvasSize: CGSize,
    zoomFactor: CGFloat
  ) -> CGSize {
    let clampedX = max(0, min(canvasSize.width, focalPoint.x))
    let clampedY = max(0, min(canvasSize.height, focalPoint.y))
    return CGSize(
      width: (canvasSize.width / 2 - clampedX) * zoomFactor,
      height: (canvasSize.height / 2 - clampedY) * zoomFactor
    )
  }

  var body: some View {
    ZStack {
      // Magnified document content centered directly on focalPoint
      ZStack {
        DocumentView(
          kind: doc.kind,
          size: canvasSize,
          fields: doc.fields,
          redactions: redactions,
          watermark: nil,
          showFieldOverlays: false,
          imageFileName: currentImageFileName,
          isVaulted: doc.isVaulted,
          imageAdjustment: doc.imageAdjustment,
          preloadedImage: preloadedImage
        )
        .frame(width: canvasSize.width, height: canvasSize.height)
        .scaleEffect(zoomFactor, anchor: .center)
        .offset(Self.contentOffset(for: focalPoint, canvasSize: canvasSize, zoomFactor: zoomFactor))
      }
      .frame(width: loupeDiameter, height: loupeDiameter)
      .background(ShieldTheme.cardBackground(scheme))
      .clipShape(Circle())

      // High-contrast dual-layer reticle (readable on white paper, photos, and black masks)
      ZStack {
        Rectangle()
          .fill(Color.white.opacity(0.92))
          .frame(width: 18, height: 3.5)
        Rectangle()
          .fill(Color.white.opacity(0.92))
          .frame(width: 3.5, height: 18)
        Rectangle()
          .fill(ShieldTheme.sealRed)
          .frame(width: 16, height: 1.5)
        Rectangle()
          .fill(ShieldTheme.sealRed)
          .frame(width: 1.5, height: 16)
        Circle()
          .fill(Color.white)
          .frame(width: 5, height: 5)
        Circle()
          .fill(ShieldTheme.sealRed)
          .frame(width: 3, height: 3)
      }

      // Outer lens rim with glow
      Circle()
        .stroke(
          LinearGradient(
            colors: [
              ShieldTheme.accent(scheme),
              Color.white.opacity(0.85),
              ShieldTheme.accent(scheme).opacity(0.6),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          ),
          lineWidth: 2.5
        )

      // Zoom indicator
      VStack {
        Spacer()
        Text("2.0x")
          .font(.system(size: 8, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
          .padding(.horizontal, 5)
          .padding(.vertical, 1.5)
          .background(Color.black.opacity(0.75), in: Capsule())
          .offset(y: -4)
      }
      .frame(width: loupeDiameter, height: loupeDiameter)
    }
    .frame(width: loupeDiameter, height: loupeDiameter)
    .shadow(color: Color.black.opacity(0.45), radius: 8, x: 0, y: 4)
    .position(clampedLoupeCenter)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
    .transition(.scale(scale: 0.8).combined(with: .opacity))
  }
}

// MARK: - SplitViewDividerOverlay

private struct SplitViewDividerOverlay: View {
  let canvasSize: CGSize
  @Binding var position: CGFloat
  let scheme: ColorScheme

  private var dividerX: CGFloat {
    canvasSize.width * max(0.02, min(0.98, position))
  }

  var body: some View {
    ZStack {
      // Vertical dividing line with glow
      Rectangle()
        .fill(
          LinearGradient(
            colors: [
              ShieldTheme.accent(scheme).opacity(0.85),
              Color.white,
              ShieldTheme.accent(scheme).opacity(0.85),
            ],
            startPoint: .top,
            endPoint: .bottom
          )
        )
        .frame(width: 2.5, height: canvasSize.height)
        .shadow(color: Color.black.opacity(0.55), radius: 4, x: 0, y: 0)
        .position(x: dividerX, y: canvasSize.height / 2)

      // Center interactive grab handle
      HStack(spacing: 3) {
        Image(systemName: "arrow.left.and.right")
          .font(.system(size: 11, weight: .bold))
          .foregroundStyle(ShieldTheme.accentText)
      }
      .frame(width: 32, height: 32)
      .background(ShieldTheme.accent(scheme), in: Circle())
      .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
      .shadow(color: Color.black.opacity(0.4), radius: 6, x: 0, y: 2)
      .frame(width: 44, height: 44)
      .contentShape(Circle())
      .position(x: dividerX, y: canvasSize.height / 2)
      .highPriorityGesture(
        DragGesture(minimumDistance: 1, coordinateSpace: .local)
          .onChanged { value in
            let newPos = max(0.05, min(0.95, value.location.x / max(canvasSize.width, 1)))
            if abs(newPos - 0.5) < 0.02 && abs(position - 0.5) >= 0.02 {
              if ShieldHaptics.isEnabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            }
            position = newPos
          }
      )

      // Left tag: ORIGINAL
      Text(LanguageManager.shared.editor("editor_original"))
        .font(.system(size: 8, weight: .black, design: .rounded))
        .foregroundStyle(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Color.black.opacity(0.65), in: Capsule())
        .position(x: max(32, dividerX - 44), y: 24)

      // Right tag: PROTEGIDO
      Text(LanguageManager.shared.editor("editor_protected"))
        .font(.system(size: 8, weight: .black, design: .rounded))
        .foregroundStyle(ShieldTheme.accentText)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(ShieldTheme.accent(scheme), in: Capsule())
        .position(x: min(canvasSize.width - 44, dividerX + 48), y: 24)
    }
    .allowsHitTesting(true)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      LanguageManager.shared.editor("editor_before_and_after_comparison_slider")
    )
    .accessibilityValue(String(format: "%.0f%%", position * 100))
    .accessibilityAdjustableAction { direction in
      switch direction {
      case .increment:
        position = min(0.95, position + 0.05)
      case .decrement:
        position = max(0.05, position - 0.05)
      @unknown default:
        break
      }
    }
  }
}
