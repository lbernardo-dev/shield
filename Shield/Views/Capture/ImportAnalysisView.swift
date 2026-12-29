import SwiftUI

/// What the person sees while MaskID prepares and reads a document. It lasts exactly as long as
/// the work does: the result is shown while the last steps finish, never by adding a wait.
struct ImportAnalysisView: View {
    enum Stage: Equatable {
        case preparing(message: String, progress: Double?)
        case reading(pagesRead: Int, pageCount: Int)
        /// `areas` are on the first page, the one on screen.
        case found(count: Int, areas: [CGRect])
        case nothingFound
    }

    let stage: Stage
    let page: UIImage?
    let onCancel: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects

    private var isStill: Bool { reduceMotion || reduceDecorativeEffects }

    var body: some View {
        ViewThatFits(in: .vertical) {
            content(characterSize: 190, showsPage: true)
            content(characterSize: 130, showsPage: false)
            ScrollView { content(characterSize: 100, showsPage: false) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ShieldTheme.pageBackground(scheme).ignoresSafeArea())
        .onChange(of: message) { _, message in
            AccessibilityNotification.Announcement(message).post()
        }
    }

    private func content(characterSize: CGFloat, showsPage: Bool) -> some View {
        VStack(spacing: ShieldTheme.s6) {
            VStack(spacing: -characterSize * 0.13) {
                CharacterSpot(mood: mood, size: characterSize) {
                    if page == nil || !showsPage { ProgressView().controlSize(.large).padding(ShieldTheme.s6) }
                }
                if showsPage, let page { pageCard(page) }
            }
            VStack(spacing: ShieldTheme.s3) {
                Text(message)
                    .shieldHeading(18)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("capture.processing.message")
                if let detail {
                    Text(detail)
                        .shieldFont(14)
                        .monospacedDigit()
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let progress {
                    ProgressView(value: progress)
                        .tint(ShieldTheme.accentColor(scheme))
                        .frame(maxWidth: 240)
                        .accessibilityHidden(detail != nil)
                } else if page == nil {
                    ProgressView()
                        .tint(ShieldTheme.accentColor(scheme))
                }
            }
            ShieldButton(label: LanguageManager.shared.common("common_cancel"), style: .secondary, action: onCancel)
                .frame(maxWidth: 220)
        }
        .padding(ShieldTheme.s5)
        .frame(maxWidth: ShieldTheme.readableWidth)
    }

    private func pageCard(_ page: UIImage) -> some View {
        // Exact size, so the character always peeks right over the edge of the page.
        let scale = min(230 / max(page.size.width, 1), 290 / max(page.size.height, 1))
        return Image(uiImage: page)
            .resizable()
            .frame(width: page.size.width * scale, height: page.size.height * scale)
            .overlay { if case .found(_, let areas) = stage { highlights(areas) } }
            .modifier(ReadingLight(isOn: isReading && !isStill))
            .printedCard()
            .accessibilityHidden(true)
    }

    private var isReading: Bool {
        if case .reading = stage { true } else { false }
    }

    private func highlights(_ areas: [CGRect]) -> some View {
        GeometryReader { geometry in
            ForEach(areas.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(ShieldTheme.highlight.opacity(0.55))
                    .frame(width: areas[index].width * geometry.size.width, height: areas[index].height * geometry.size.height)
                    .offset(x: areas[index].minX * geometry.size.width, y: areas[index].minY * geometry.size.height)
            }
        }
        .transition(.opacity)
    }

    private var mood: MaskedCharacter.Mood {
        switch stage {
        case .preparing: .listening
        case .reading: .working
        case .found: .attention
        case .nothingFound: .clear
        }
    }

    private var message: String {
        let strings = LanguageManager.shared
        switch stage {
        case .preparing(let message, _): return message
        case .reading: return strings.capture("capture_analysis_reading")
        case .found(1, _): return strings.capture("capture_analysis_found_one")
        case .found(let count, _): return strings.capture("capture_analysis_found", count)
        case .nothingFound: return strings.capture("capture_analysis_nothing_found")
        }
    }

    private var detail: String? {
        let strings = LanguageManager.shared
        switch stage {
        case .preparing: return nil
        case .reading(_, 1): return strings.capture("capture_analysis_on_device")
        case .reading(let pagesRead, let pageCount):
            return strings.capture("capture_analysis_pages", pagesRead, pageCount)
        case .found: return strings.capture("capture_analysis_found_detail")
        case .nothingFound: return strings.capture("capture_analysis_nothing_found_detail")
        }
    }

    private var progress: Double? {
        switch stage {
        case .preparing(_, let progress): progress
        case .reading(let pagesRead, let pageCount) where pageCount > 1: Double(pagesRead) / Double(pageCount)
        default: nil
        }
    }
}

/// A light that goes down the page in step with the character's eyes and marks the text it reads.
private struct ReadingLight: ViewModifier {
    let isOn: Bool
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isOn || scenePhase != .active)) { timeline in
            let row = ReadingSweep.position(at: timeline.date).y
            content.visualEffect { [isOn] view, geometry in
                view.layerEffect(
                    ShaderLibrary.readingLight(
                        .float(row * (geometry.size.height + 40) - 10), .color(Color(hex: "F3C63F"))),
                    maxSampleOffset: CGSize(width: 12, height: 6), isEnabled: isOn)
            }
        }
    }
}

#Preview("Stages") {
    ScrollView(.horizontal) {
        HStack {
            ForEach(Array([
                ImportAnalysisView.Stage.preparing(message: "Procesando páginas…", progress: 0.4),
                .reading(pagesRead: 1, pageCount: 3), .found(count: 14, areas: []), .nothingFound
            ].enumerated()), id: \.offset) { _, stage in
                ImportAnalysisView(stage: stage, page: nil, onCancel: {}).frame(width: 360)
            }
        }
    }
}
