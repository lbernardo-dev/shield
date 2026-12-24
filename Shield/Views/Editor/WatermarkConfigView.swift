import SwiftUI

// MARK: - WatermarkConfigView

struct WatermarkConfigView: View {
    let lang: AppLanguage
    let defaultText: String
    @Binding var isPresented: Bool
    let onSave: (Watermark?) -> Void
    @Environment(\.colorScheme) var scheme

    @State private var text: String
    @State private var opacity: Double
    @State private var isRepeating: Bool
    @State private var selectedColor: Color

    init(watermark: Watermark?, lang: AppLanguage, defaultText: String, isPresented: Binding<Bool>, onSave: @escaping (Watermark?) -> Void) {
        self.lang = lang
        self.defaultText = defaultText
        self._isPresented = isPresented
        self.onSave = onSave
        self._text = State(initialValue: watermark?.text ?? defaultText)
        self._opacity = State(initialValue: watermark?.opacity ?? 0.18)
        self._isRepeating = State(initialValue: watermark?.isRepeating ?? true)
        self._selectedColor = State(initialValue: watermark != nil ? Color(hex: watermark!.colorHex) : .black)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(LanguageManager.shared.editor("editor_watermark_title"))
                    .shieldFont(17, weight: .bold)
                    .foregroundColor(ShieldTheme.primary(scheme))
                Spacer()
                Button {
                    onSave(nil)
                    isPresented = false
                } label: {
                    Text(LanguageManager.shared.editor("editor_watermark_remove"))
                        .shieldFont(13, weight: .semibold)
                        .foregroundColor(ShieldTheme.danger)
                }
                Button {
                    isPresented = false
                } label: {
                    Image(systemName: "xmark")
                        .shieldFont(13, weight: .medium)
                        .foregroundColor(ShieldTheme.tertiary(scheme))
                        .frame(width: 28, height: 28)
                        .background(ShieldTheme.rowBackground(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.horizontal, ShieldTheme.s5)
            .padding(.top, 18)
            .padding(.bottom, 14)

            ShieldDivider()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Anti-fraud security banner
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.shield.fill")
                            .shieldFont(18, weight: .semibold)
                            .foregroundColor(ShieldTheme.accentInk)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LanguageManager.shared.editor("editor_watermark_antifraud_badge"))
                                .shieldFont(12, weight: .bold)
                                .foregroundColor(ShieldTheme.primary(scheme))
                            Text(LanguageManager.shared.editor("editor_watermark_antifraud_desc"))
                                .shieldFont(11)
                                .foregroundColor(ShieldTheme.secondary(scheme))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(ShieldTheme.accentDim(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(ShieldTheme.accentStroke(scheme), lineWidth: 0.8)
                    )

                    // Text field
                    VStack(alignment: .leading, spacing: 8) {
                        label(LanguageManager.shared.editor("editor_watermark_text"))
                        TextField(LanguageManager.shared.editor("editor_watermark_placeholder"), text: $text)
                            .shieldFont(14)
                            .foregroundColor(ShieldTheme.primary(scheme))
                            .padding(.horizontal, 12)
                            .frame(height: 40)
                            .background(ShieldTheme.rowBackground(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(ShieldTheme.line(scheme), lineWidth: 0.5)
                            )
                    }

                    // Anti-fraud quick templates (purpose + date)
                    VStack(alignment: .leading, spacing: 8) {
                        label(LanguageManager.shared.editor("editor_watermark_presets_label"))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(presetKeys, id: \.self) { key in
                                    Button {
                                        text = LanguageManager.shared.editor(key, todayLabel)
                                    } label: {
                                        Text(LanguageManager.shared.editor(key, todayLabel))
                                            .shieldFont(12, weight: .semibold)
                                            .foregroundColor(ShieldTheme.primary(scheme))
                                            .padding(.horizontal, 12)
                                            .frame(height: 32)
                                            .background(ShieldTheme.rowBackground(scheme))
                                            .clipShape(Capsule())
                                            .overlay(Capsule().stroke(ShieldTheme.line(scheme), lineWidth: 0.5))
                                    }
                                    .buttonStyle(ScaleButtonStyle())
                                }
                            }
                        }
                    }

                    // Opacity
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            label(LanguageManager.shared.editor("editor_watermark_opacity"))
                            Spacer()
                            Text("\(Int(opacity * 100))%")
                                .shieldFont(12, weight: .semibold)
                                .foregroundColor(ShieldTheme.secondary(scheme))
                        }
                        Slider(value: $opacity, in: 0.05...0.6, step: 0.01)
                            .tint(ShieldTheme.accentInk)
                    }

                    // Color
                    HStack {
                        label(LanguageManager.shared.editor("editor_watermark_color"))
                        Spacer()
                        ColorPicker("", selection: $selectedColor, supportsOpacity: false)
                            .labelsHidden()
                            .frame(width: 32, height: 32)
                    }

                    // Repeat toggle
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LanguageManager.shared.editor("editor_watermark_tile_title"))
                                .shieldFont(14, weight: .semibold)
                                .foregroundColor(ShieldTheme.primary(scheme))
                            Text(LanguageManager.shared.editor("editor_watermark_tile_desc"))
                                .shieldFont(11)
                                .foregroundColor(ShieldTheme.tertiary(scheme))
                        }
                        Spacer()
                        Toggle("", isOn: $isRepeating)
                            .labelsHidden()
                            .tint(ShieldTheme.accentInk)
                    }

                    // Live preview
                    VStack(alignment: .leading, spacing: 8) {
                        label(LanguageManager.shared.editor("editor_preview"))
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(hex: "E8E4D8"))
                                .frame(height: 70)
                            if !text.isEmpty {
                                Canvas { context, size in
                                    drawWatermark(context: &context, size: size, watermark: previewWatermark)
                                }
                                .frame(height: 70)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(ShieldTheme.line(scheme), lineWidth: 0.5))
                    }
                }
                .padding(.horizontal, ShieldTheme.s5)
                .padding(.vertical, 16)
            }

            // Save button
            VStack(spacing: 0) {
                ShieldDivider()
                Button {
                    onSave(previewWatermark)
                    isPresented = false
                } label: {
                    Text(LanguageManager.shared.editor("editor_watermark_apply"))
                        .shieldFont(15, weight: .bold)
                        .foregroundColor(ShieldTheme.accentText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(text.isEmpty ? ShieldTheme.rowBackground(scheme) : ShieldTheme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(ScaleButtonStyle())
                .disabled(text.isEmpty)
                .padding(.horizontal, ShieldTheme.s5)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
        }
    }

    private let presetKeys = [
        "editor_watermark_preset_antifraud",
        "editor_watermark_preset_rental",
        "editor_watermark_preset_job",
        "editor_watermark_preset_hotel",
        "editor_watermark_preset_verification",
        "editor_watermark_preset_no_original",
        "editor_watermark_preset_confidential"
    ]

    private var todayLabel: String {
        Date().formatted(
            Date.FormatStyle(date: .numeric)
                .locale(Locale(identifier: lang.rawValue))
        )
    }

    private var previewWatermark: Watermark {
        let uiColor = UIColor(selectedColor)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        let hex = String(format: "%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
        return Watermark(text: text, opacity: opacity, isRepeating: isRepeating, colorHex: hex)
    }

    @ViewBuilder
    private func label(_ text: String) -> some View {
        Text(text)
            .shieldFont(10, weight: .bold)
            .foregroundColor(ShieldTheme.tertiary(scheme))
            .tracking(0.5)
    }
}
