import SwiftUI

/// Everything needed to add a document: the camera first, then whatever is already saved.
struct CaptureMenuView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var verticalFoldWidth: CGFloat = 0
    let bottomInset: CGFloat
    var purpose: RedactionMode?
    let selectedScanType: ScanDocumentType
    let showGuide: Bool
    let onClose: () -> Void
    let onToggleGuide: () -> Void
    let onSelectScanType: (ScanDocumentType) -> Void
    let onScan: () -> Void
    let onPhotos: () -> Void
    let onFiles: () -> Void
    let onCloud: () -> Void

    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView(showsIndicators: false) {
                let isWide = horizontalSizeClass == .regular && !typeSize.isAccessibilitySize
                let layout = isWide
                    ? AnyLayout(HStackLayout(alignment: .top, spacing: ShieldTheme.s5 + verticalFoldWidth))
                    : AnyLayout(VStackLayout(alignment: .leading, spacing: ShieldTheme.s5))
                layout {
                    scanCard.frame(maxWidth: .infinity)
                    sources.frame(maxWidth: .infinity)
                }
                .frame(maxWidth: ShieldTheme.workspaceWidth)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, ShieldTheme.s4)
                .padding(.top, ShieldTheme.s2)
                .padding(.bottom, max(ShieldTheme.s5, bottomInset + ShieldTheme.s3))
            }
            .background { DuoVerticalDivisionReader(width: $verticalFoldWidth) }
        }
        .sensoryFeedback(.selection, trigger: selectedScanType) { _, _ in ShieldHaptics.isEnabled }
    }

    private var topBar: some View {
        ZStack {
            Text(strings.capture("capture_add_document"))
                .shieldFont(17, weight: .semibold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .lineLimit(1)
                .padding(.horizontal, 56)
                .accessibilityAddTraits(.isHeader)
            HStack {
                DockIconAction(strings.common("common_close"), icon: "xmark", action: onClose)
                    .accessibilityIdentifier("capture.close")
                Spacer()
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.top, ShieldTheme.topChromePadding)
        .padding(.bottom, ShieldTheme.s2)
    }

    // MARK: Camera

    private var scanCard: some View {
        VStack(spacing: ShieldTheme.s4) {
            if let purpose {
                Label(strings.capture("capture_for_purpose", purpose.localizedLabel), systemImage: purpose.icon)
                    .shieldFont(15, weight: .semibold)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, ShieldTheme.s4)
                    .accessibilityIdentifier("capture.purpose")
            }
            framePreview
            VStack(spacing: ShieldTheme.s2) {
                ScrollViewReader { proxy in
                    DockChips {
                        ForEach(ScanDocumentType.allCases) { type in
                            ToolChip(
                                title: type.label(), icon: type.icon,
                                state: type == selectedScanType ? .selected : .normal
                            ) { onSelectScanType(type) }
                                .id(type)
                        }
                    }
                    .onAppear {
                        Task { @MainActor in
                            await Task.yield()
                            proxy.scrollTo(selectedScanType, anchor: .center)
                        }
                    }
                    .onChange(of: selectedScanType) { _, type in
                        withAnimation(reduceMotion ? nil : ShieldMotion.state) {
                            proxy.scrollTo(type, anchor: .center)
                        }
                    }
                }
                Toggle(isOn: Binding(get: { showGuide }, set: { _ in onToggleGuide() })) {
                    Text(strings.capture("capture_show_guide"))
                        .shieldFont(15)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                }
                .tint(ShieldTheme.accentColor(scheme))
                .frame(minHeight: 44)
                .padding(.horizontal, ShieldTheme.s4)
                .accessibilityIdentifier("capture.toggleGuide")
            }
            ShieldButton(label: strings.capture("capture_scan_document"), icon: "camera.fill", action: onScan)
                .accessibilityIdentifier("capture.scan")
                .padding(.horizontal, ShieldTheme.s4)
        }
        .padding(.vertical, ShieldTheme.s4)
        .background(ShieldTheme.cardBackground(scheme))
        .clipShape(.rect(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(ShieldTheme.line(scheme)) }
    }

    /// The frame the camera will show, with the proportions of the chosen document.
    private var framePreview: some View {
        let isFree = selectedScanType == .freeform || !showGuide
        let height: CGFloat = typeSize.isAccessibilitySize ? 96 : 150
        return RoundedRectangle(cornerRadius: 14)
            .fill(ShieldTheme.accentDim(scheme))
            .strokeBorder(
                ShieldTheme.accentColor(scheme),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: isFree ? [2, 7] : []))
            .overlay {
                Image(systemName: isFree ? "viewfinder" : selectedScanType.icon)
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .contentTransition(.symbolEffect(.replace))
            }
            .aspectRatio(isFree ? 1.3 : selectedScanType.aspectRatio, contentMode: .fit)
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .animation(reduceMotion ? nil : ShieldMotion.navigation, value: selectedScanType)
            .animation(reduceMotion ? nil : ShieldMotion.navigation, value: showGuide)
            .accessibilityHidden(true)
    }

    // MARK: Already saved

    private var sources: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            Text(strings.capture("capture_other_sources_title"))
                .shieldFont(17, weight: .semibold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                source("photos", icon: "photo.on.rectangle", key: "capture_from_photos", action: onPhotos)
                Divider().padding(.leading, 60)
                source("files", icon: "folder", key: "capture_from_files", action: onFiles)
                Divider().padding(.leading, 60)
                source("cloud", icon: "icloud.and.arrow.down", key: "capture_from_cloud", action: onCloud)
            }
            .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(ShieldTheme.line(scheme)) }
            Label(strings.capture("capture_privacy_note"), systemImage: "lock.fill")
                .shieldFont(13)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, ShieldTheme.s1)
        }
    }

    private func source(_ id: String, icon: String, key: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: ShieldTheme.s3) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(strings.capture(key))
                        .shieldFont(16, weight: .semibold)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                    Text(strings.capture(key + "_detail"))
                        .shieldFont(13)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ShieldTheme.tertiary(scheme))
            }
            .padding(.horizontal, ShieldTheme.s4)
            .padding(.vertical, ShieldTheme.s2)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("capture.source.\(id)")
    }
}
