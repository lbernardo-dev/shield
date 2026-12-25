import SwiftUI

// MARK: - OCREngineSettingsView

struct OCREngineSettingsView: View {
    @StateObject private var engineManager = OCREngineManager.shared
    @Environment(\.colorScheme) private var scheme
    @State private var diagnosticOutput: String? = nil
    @State private var isRunningDiagnostic = false

    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_ocr_engine_title"),
            subtitle: strings.settings("settings_ocr_engine_header_desc")
        ) {
            SettingsCardSection(title: strings.settings("settings_ocr_active_engine"), icon: "text.viewfinder") {
                ForEach(OCREngineMode.allCases) { mode in
                    if mode != OCREngineMode.allCases.first { SettingsRowDivider(inset: ShieldTheme.s4) }
                    engineRow(mode)
                }
            }

            SettingsCardSection(title: strings.settings("settings_ocr_enhancement_title"), icon: "wand.and.stars") {
                if engineManager.activeMode == .visionStandard {
                    Text(strings.settings("settings_ocr_enhancement_auto_only"))
                        .shieldFont(13)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, ShieldTheme.s4)
                        .padding(.top, ShieldTheme.s3)
                        .padding(.bottom, ShieldTheme.s1)
                }
                option("shadow", "settings_ocr_shadow_removal", $engineManager.enableShadowRemoval)
                    .disabled(engineManager.activeMode == .visionStandard)
                    .opacity(engineManager.activeMode == .visionStandard ? 0.55 : 1)
                SettingsRowDivider()
                option("circle.lefthalf.filled", "settings_ocr_contrast", $engineManager.enableAdaptiveContrast)
                    .disabled(engineManager.activeMode == .visionStandard)
                    .opacity(engineManager.activeMode == .visionStandard ? 0.55 : 1)
                SettingsRowDivider()
                option("rotate.right", "settings_ocr_deskew", $engineManager.enableDeskew)
                    .disabled(engineManager.activeMode == .visionStandard)
                    .opacity(engineManager.activeMode == .visionStandard ? 0.55 : 1)
            }

            SettingsCardSection(title: strings.settings("settings_ocr_diagnostics"), icon: "checkmark.circle") {
                VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                    Text(diagnosticOutput ?? strings.settings("settings_ocr_diagnostics_desc"))
                        .shieldFont(15)
                        .foregroundStyle(
                            diagnosticOutput == nil ? ShieldTheme.secondary(scheme) : ShieldTheme.primary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                    ShieldButton(
                        label: strings.settings("settings_ocr_run_test"), style: .secondary,
                        isLoading: isRunningDiagnostic, action: runDiagnostic)
                }
                .padding(ShieldTheme.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func engineRow(_ mode: OCREngineMode) -> some View {
        let isSelected = engineManager.activeMode == mode
        return Button {
            withAnimation(ShieldMotion.state) { engineManager.activeMode = mode }
        } label: {
            HStack(spacing: ShieldTheme.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title)
                        .shieldFont(17, weight: .medium)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                    Text(mode.subtitle)
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: ShieldTheme.s2)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(ShieldTheme.s4)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func option(_ icon: String, _ key: String, _ isOn: Binding<Bool>) -> some View {
        SettingsControlRow(
            icon: icon, title: strings.settings(key), subtitle: strings.settings("\(key)_desc")
        ) {
            Toggle(strings.settings(key), isOn: isOn)
                .labelsHidden()
                .tint(ShieldTheme.accentColor(scheme))
        }
    }

    /// Reads a drawn sample with the current options, so the result reflects this device.
    private func runDiagnostic() {
        isRunningDiagnostic = true
        diagnosticOutput = nil

        Task {
            let expected = ["12345678Z", "AAA123456", "SAMPLE"]
            let start = ContinuousClock.now
            let text = await OCRService.recognizeText(in: Self.sampleImage(expected)).joined(separator: " ")
            let elapsed = ContinuousClock.now - start
            let compact = text.replacingOccurrences(of: " ", with: "")
            let found = expected.filter(compact.contains).count
            let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18

            isRunningDiagnostic = false
            diagnosticOutput = strings.settings(
                found == expected.count ? "settings_ocr_check_passed" : "settings_ocr_check_partial",
                found, expected.count, seconds
            )
        }
    }

    private static func sampleImage(_ lines: [String]) -> UIImage {
        let size = CGSize(width: 1000, height: 600)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            for (index, line) in lines.enumerated() {
                (line as NSString).draw(
                    at: CGPoint(x: 80, y: 80 + index * 150),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 64), .foregroundColor: UIColor.black]
                )
            }
        }
    }
}
