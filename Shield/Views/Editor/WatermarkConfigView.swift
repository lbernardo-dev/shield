import SwiftUI

// MARK: - WatermarkConfigView

/// Says on the copy itself who it is for, what for and when, so it is harder to reuse.
struct WatermarkConfigView: View {
    let lang: AppLanguage
    @Binding var isPresented: Bool
    let onSave: (Watermark?) -> Void

    private let hadMark: Bool
    @State private var text: String
    @State private var opacity: Double
    @State private var isRepeating: Bool
    @State private var color: Color
    @State private var recipient = ""
    @State private var purpose = ""
    @State private var includesDate = true
    @FocusState private var focus: String?
    @Environment(\.colorScheme) private var scheme

    private var strings: LanguageManager { .shared }

    init(watermark: Watermark?, lang: AppLanguage, isPresented: Binding<Bool>, onSave: @escaping (Watermark?) -> Void) {
        self.lang = lang
        self._isPresented = isPresented
        self.onSave = onSave
        hadMark = watermark != nil
        _text = State(initialValue: watermark?.text ?? "")
        _opacity = State(initialValue: watermark?.opacity ?? 0.18)
        _isRepeating = State(initialValue: watermark?.isRepeating ?? true)
        _color = State(initialValue: Color(hex: watermark?.colorHex ?? "000000"))
        _recipient = State(initialValue: watermark?.recipient ?? "")
        _purpose = State(initialValue: watermark?.purpose ?? "")
        _includesDate = State(initialValue: watermark?.includesDate ?? true)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ShieldTheme.s5) {
                    preview
                    section("editor_mark_who") {
                        VStack(spacing: 0) {
                            field("editor_mark_recipient_field", text: $recipient, identifier: "recipient")
                            ShieldDivider()
                            field("editor_mark_purpose_field", text: $purpose, identifier: "purpose")
                            ShieldDivider()
                            Toggle(strings.editor("editor_mark_date"), isOn: $includesDate)
                                .tint(ShieldTheme.accentColor(scheme))
                                .padding(.horizontal, ShieldTheme.s4)
                                .frame(minHeight: 52)
                        }
                    }
                    section("editor_mark_phrase") {
                        VStack(spacing: 0) {
                            field("editor_watermark_placeholder", text: $text, identifier: "text")
                            ShieldDivider()
                            DockChips {
                                ForEach(Self.phrases, id: \.self) { key in
                                    let phrase = strings.editor(key, today)
                                    ToolChip(
                                        title: phrase, icon: "text.quote", state: text == phrase ? .selected : .normal
                                    ) { text = phrase }
                                }
                            }
                            .padding(.vertical, ShieldTheme.s3)
                        }
                    }
                    section("editor_mark_look") {
                        VStack(spacing: 0) {
                            HStack(spacing: ShieldTheme.s3) {
                                Text(strings.editor("editor_mark_strength"))
                                Slider(value: $opacity, in: 0.05...0.6, step: 0.01)
                                    .tint(ShieldTheme.accentColor(scheme))
                                    .accessibilityLabel(strings.editor("editor_mark_strength"))
                                Text(opacity, format: .percent.precision(.fractionLength(0)))
                                    .monospacedDigit()
                                    .foregroundStyle(ShieldTheme.secondary(scheme))
                            }
                            .padding(.horizontal, ShieldTheme.s4)
                            .frame(minHeight: 52)
                            ShieldDivider()
                            ColorPicker(strings.editor("editor_mark_color"), selection: $color, supportsOpacity: false)
                                .padding(.horizontal, ShieldTheme.s4)
                                .frame(minHeight: 52)
                            ShieldDivider()
                            Toggle(strings.editor("editor_watermark_tile_title"), isOn: $isRepeating)
                                .tint(ShieldTheme.accentColor(scheme))
                                .padding(.horizontal, ShieldTheme.s4)
                                .frame(minHeight: 52)
                        }
                    }
                }
                .shieldFont(16)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .padding(ShieldTheme.s4)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ShieldTheme.pageBackground(scheme))
            .navigationTitle(strings.editor("editor_watermark_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.common("common_cancel")) { isPresented = false }
                        .accessibilityIdentifier("editor.watermark.close")
                }
                if hadMark {
                    ToolbarItem(placement: .destructiveAction) {
                        Button(strings.editor("editor_watermark_remove"), role: .destructive) {
                            onSave(nil)
                            isPresented = false
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                ShieldButton(label: strings.editor("editor_watermark_apply"), icon: "checkmark") {
                    onSave(mark)
                    isPresented = false
                }
                .disabled(mark.text.isEmpty)
                .opacity(mark.text.isEmpty ? 0.5 : 1)
                .accessibilityIdentifier("editor.watermark.apply")
                .padding(ShieldTheme.s4)
                .bottomBarFade(scheme)
            }
        }
        .onChange(of: [recipient, purpose, includesDate.description]) { _, _ in
            let phrase = Self.phrase(
                recipient: recipient, purpose: purpose, date: includesDate ? today : nil)
            if let phrase { text = phrase }
        }
    }

    /// "Solo para Ana Ruiz · Contrato de alquiler · 25/12/2026". Nil until it says who or what for.
    static func phrase(recipient: String, purpose: String, date: String?) -> String? {
        let who = recipient.trimmingCharacters(in: .whitespacesAndNewlines)
        let what = purpose.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !who.isEmpty || !what.isEmpty else { return nil }
        let start = LanguageManager.shared.editor("editor_mark_only_for", who.isEmpty ? what : who)
        return ([start] + (who.isEmpty || what.isEmpty ? [] : [what]) + [date].compactMap { $0 }).joined(separator: " · ")
    }

    private static let phrases = [
        "editor_watermark_preset_antifraud", "editor_watermark_preset_rental", "editor_watermark_preset_job",
        "editor_watermark_preset_hotel", "editor_watermark_preset_verification",
        "editor_watermark_preset_no_original", "editor_watermark_preset_confidential",
    ]

    private var preview: some View {
        let mark = mark
        return Canvas { context, size in
            guard !mark.text.isEmpty else { return }
            drawWatermark(context: &context, size: size, watermark: mark)
        }
        .frame(height: 170)
        .frame(maxWidth: .infinity)
        .background(isLightMarkColor ? Color(hex: "1E293B") : Color(hex: "F4F1E8"), in: .rect(cornerRadius: 18))
        .overlay {
            if mark.text.isEmpty {
                Text(strings.editor("editor_mark_hint"))
                    .shieldFont(15)
                    .foregroundStyle(isLightMarkColor ? Color.white.opacity(0.85) : Color(hex: "4A5568"))
                    .padding()
            }
        }
        .clipShape(.rect(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(ShieldTheme.line(scheme), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(strings.editor("editor_preview"))
        .accessibilityValue(mark.text)
    }

    private func section(_ key: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s2) {
            Text(strings.editor(key))
                .shieldFont(15, weight: .semibold)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .accessibilityAddTraits(.isHeader)
            content()
                .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 18))
                .clipShape(.rect(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(ShieldTheme.line(scheme), lineWidth: 1))
        }
    }

    private func field(_ key: String, text: Binding<String>, identifier: String) -> some View {
        TextField(strings.editor(key), text: text)
            .focused($focus, equals: identifier)
            .accessibilityIdentifier("editor.watermark.\(identifier)")
            .padding(.horizontal, ShieldTheme.s4)
            .frame(maxWidth: .infinity, minHeight: 52)
            .contentShape(.rect)
            .onTapGesture { focus = identifier }
    }

    private var today: String {
        Date().formatted(Date.FormatStyle(date: .numeric).locale(Locale(identifier: lang.rawValue)))
    }

    private var isLightMarkColor: Bool {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (0.299 * r + 0.587 * g + 0.114 * b) > 0.78
    }

    private var mark: Watermark {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        // Wide colors go past 1 and would not fit in two digits.
        let hex = [red, green, blue].map { String(format: "%02X", Int((min(1, max(0, $0)) * 255).rounded())) }.joined()
        return Watermark(
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            opacity: opacity, isRepeating: isRepeating, colorHex: hex,
            recipient: recipient.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : recipient,
            purpose: purpose.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : purpose,
            includesDate: includesDate)
    }
}
