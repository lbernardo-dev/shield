import SwiftUI

// MARK: - Normalized document geometry

nonisolated enum NormalizedDocumentGeometry {
    static func point(_ point: CGPoint, in size: CGSize) -> CGPoint {
        DocumentCoordinateTransform.viewportToCanonical(point: point, in: size)
    }

    static func rect(_ rect: CGRect, minimumSize: CGFloat = 0.02) -> CGRect {
        DocumentCoordinateTransform.clampedCanonicalRect(rect, minimumSize: minimumSize)
    }

    static func clamp(_ value: CGFloat) -> CGFloat {
        DocumentCoordinateTransform.clamp(value)
    }
}

// MARK: - MaskStyle

enum MaskStyle: String, CaseIterable, Identifiable, Codable {
    case block
    case blockWhite
    case pixelate
    case blurStrong
    case blurSoft
    case diagonal
    case secure
    case redactedTag
    case semi

    var id: String { rawValue }

    var isPremium: Bool {
        switch self {
        case .block, .blockWhite: return false
        default: return true
        }
    }

    var isBlur: Bool { self == .blurStrong || self == .blurSoft }

    /// Visual obfuscation can be useful for presentation, but it is not a
    /// security boundary. Verified exports replace these styles with an
    /// opaque redaction before flattening the page.
    var isVisualObfuscation: Bool {
        switch self {
        case .pixelate, .blurStrong, .blurSoft, .semi:
            return true
        default:
            return false
        }
    }

    var secureExportStyle: MaskStyle {
        isVisualObfuscation ? .secure : self
    }

    var localizedLabel: String {
        switch self {
        case .block:        return LanguageManager.shared.model("model_mask_style_block")
        case .blockWhite:   return LanguageManager.shared.model("model_mask_style_block_white")
        case .pixelate:     return LanguageManager.shared.model("model_mask_style_pixelate")
        case .blurStrong:   return LanguageManager.shared.model("model_mask_style_blur_strong")
        case .blurSoft:     return LanguageManager.shared.model("model_mask_style_blur_soft")
        case .diagonal:     return LanguageManager.shared.model("model_mask_style_diagonal")
        case .secure:       return LanguageManager.shared.model("model_mask_style_secure")
        case .redactedTag:  return LanguageManager.shared.model("model_mask_style_redacted_tag")
        case .semi:         return LanguageManager.shared.model("model_mask_style_semi")
        }
    }

    func label(lang: AppLanguage) -> String {
        switch self {
        case .block:        return LanguageManager.shared.t("model_mask_style_block", table: "Model", language: lang)
        case .blockWhite:   return LanguageManager.shared.t("model_mask_style_block_white", table: "Model", language: lang)
        case .pixelate:     return LanguageManager.shared.t("model_mask_style_pixelate", table: "Model", language: lang)
        case .blurStrong:   return LanguageManager.shared.t("model_mask_style_blur_strong", table: "Model", language: lang)
        case .blurSoft:     return LanguageManager.shared.t("model_mask_style_blur_soft", table: "Model", language: lang)
        case .diagonal:     return LanguageManager.shared.t("model_mask_style_diagonal", table: "Model", language: lang)
        case .secure:       return LanguageManager.shared.t("model_mask_style_secure", table: "Model", language: lang)
        case .redactedTag:  return LanguageManager.shared.t("model_mask_style_redacted_tag", table: "Model", language: lang)
        case .semi:         return LanguageManager.shared.t("model_mask_style_semi", table: "Model", language: lang)
        }
    }
}

// MARK: - Redaction

struct Redaction: Identifiable, Equatable, Codable {
    let id: UUID
    /// Normalized rect (0..1) in document space
    var rect: CGRect
    var style: MaskStyle
    /// Placed by detection and not adjusted since. Detection may only replace these.
    var isSuggested: Bool

    init(rect: CGRect, style: MaskStyle = .block, isSuggested: Bool = false) {
        self.id = UUID()
        self.rect = NormalizedDocumentGeometry.rect(rect)
        self.style = style
        self.isSuggested = isSuggested
    }

    // Codable for CGRect
    enum CodingKeys: String, CodingKey { case id, x, y, w, h, style, isSuggested }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id    = try c.decode(UUID.self, forKey: .id)
        style = try c.decode(MaskStyle.self, forKey: .style)
        isSuggested = try c.decodeIfPresent(Bool.self, forKey: .isSuggested) ?? false
        let x = try c.decode(CGFloat.self, forKey: .x)
        let y = try c.decode(CGFloat.self, forKey: .y)
        let w = try c.decode(CGFloat.self, forKey: .w)
        let h = try c.decode(CGFloat.self, forKey: .h)
        rect = NormalizedDocumentGeometry.rect(CGRect(x: x, y: y, width: w, height: h))
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,            forKey: .id)
        try c.encode(style,         forKey: .style)
        if isSuggested { try c.encode(true, forKey: .isSuggested) }
        try c.encode(rect.origin.x, forKey: .x)
        try c.encode(rect.origin.y, forKey: .y)
        try c.encode(rect.width,    forKey: .w)
        try c.encode(rect.height,   forKey: .h)
    }
}

// MARK: - Watermark

struct Watermark: Codable, Equatable {
    var text: String
    var opacity: Double = 0.18
    var isRepeating: Bool = true   // NOTE: was `repeat` (Swift keyword) — renamed
    var colorHex: String = "000000"
    var recipient: String? = nil
    var purpose: String? = nil
    var includesDate: Bool? = nil

    var color: Color { Color(hex: colorHex) }
}

// MARK: - RedactionMode

enum RedactionMode: String, CaseIterable, Identifiable {
    case rental
    case travel
    case job
    case verify
    case legal
    case health
    case banking

    var id: String { rawValue }

    var localizedLabel: String {
        switch self {
        case .rental:  return LanguageManager.shared.model("model_redaction_mode_rental")
        case .travel:  return LanguageManager.shared.model("model_redaction_mode_travel")
        case .job:     return LanguageManager.shared.model("model_redaction_mode_job")
        case .verify:  return LanguageManager.shared.model("model_redaction_mode_verify")
        case .legal:   return LanguageManager.shared.model("model_redaction_mode_legal")
        case .health:  return LanguageManager.shared.model("model_redaction_mode_health")
        case .banking: return LanguageManager.shared.model("model_redaction_mode_banking")
        }
    }

    var icon: String {
        if ShieldTheme.activeThemeID == .halloween2026 {
            switch self {
            case .rental:  return "house.lodge.fill"
            case .travel:  return "moon.stars.fill"
            case .job:     return "person.bust.fill"
            case .verify:  return "checkmark.seal.fill"
            case .legal:   return "scroll.fill"
            case .health:  return "cross.vial.fill"
            case .banking: return "creditcard.and.123"
            }
        }
        switch self {
        case .rental:  return "house.fill"
        case .travel:  return "airplane"
        case .job:     return "briefcase.fill"
        case .verify:  return "checkmark.shield.fill"
        case .legal:   return "scalemass.fill"
        case .health:  return "heart.fill"
        case .banking: return "building.columns.fill"
        }
    }

    var color: Color {
        switch self {
        case .rental:  return Color(hex: "5E5CE6")
        case .travel:  return Color(hex: "64D2FF")
        case .job:     return Color(hex: "FF9F0A")
        case .verify:  return Color(hex: "30D158")
        case .legal:   return Color(hex: "BF5AF2")
        case .health:  return Color(hex: "FF375F")
        case .banking: return Color(hex: "34C759")
        }
    }

    var localizedSubtitle: String {
        switch self {
        case .rental:  return LanguageManager.shared.model("model_redaction_mode_rental_sub")
        case .travel:  return LanguageManager.shared.model("model_redaction_mode_travel_sub")
        case .job:     return LanguageManager.shared.model("model_redaction_mode_job_sub")
        case .verify:  return LanguageManager.shared.model("model_redaction_mode_verify_sub")
        case .legal:   return LanguageManager.shared.model("model_redaction_mode_legal_sub")
        case .health:  return LanguageManager.shared.model("model_redaction_mode_health_sub")
        case .banking: return LanguageManager.shared.model("model_redaction_mode_banking_sub")
        }
    }

    /// Whether this mode is a Pro-only preset
    var requiresPro: Bool {
        switch self {
        case .legal, .health, .banking: return true
        default: return false
        }
    }

    func label(lang: AppLanguage) -> String {
        switch self {
        case .rental:  return LanguageManager.shared.t("model_redaction_mode_rental", table: "Model", language: lang)
        case .travel:  return LanguageManager.shared.t("model_redaction_mode_travel", table: "Model", language: lang)
        case .job:     return LanguageManager.shared.t("model_redaction_mode_job", table: "Model", language: lang)
        case .verify:  return LanguageManager.shared.t("model_redaction_mode_verify", table: "Model", language: lang)
        case .legal:   return LanguageManager.shared.t("model_redaction_mode_legal", table: "Model", language: lang)
        case .health:  return LanguageManager.shared.t("model_redaction_mode_health", table: "Model", language: lang)
        case .banking: return LanguageManager.shared.t("model_redaction_mode_banking", table: "Model", language: lang)
        }
    }

    func subtitle(lang: AppLanguage) -> String {
        switch self {
        case .rental:  return LanguageManager.shared.t("model_redaction_mode_rental_sub", table: "Model", language: lang)
        case .travel:  return LanguageManager.shared.t("model_redaction_mode_travel_sub", table: "Model", language: lang)
        case .job:     return LanguageManager.shared.t("model_redaction_mode_job_sub", table: "Model", language: lang)
        case .verify:  return LanguageManager.shared.t("model_redaction_mode_verify_sub", table: "Model", language: lang)
        case .legal:   return LanguageManager.shared.t("model_redaction_mode_legal_sub", table: "Model", language: lang)
        case .health:  return LanguageManager.shared.t("model_redaction_mode_health_sub", table: "Model", language: lang)
        case .banking: return LanguageManager.shared.t("model_redaction_mode_banking_sub", table: "Model", language: lang)
        }
    }
}
