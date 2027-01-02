import SwiftUI

/// MaskID's masked character, drawn in layers from the app icon so each part can move.
/// Every measure is in the icon's own 1000-point space.
struct MaskedCharacter: View {
    enum Mood: CaseIterable {
        /// Nothing going on: it breathes and blinks.
        case idle
        /// First meeting: tips the hat.
        case greeting
        /// Waiting for a page, head tilted.
        case listening
        /// Reading: the eyes follow `ReadingSweep`.
        case working
        /// Nothing left to cover: the hat comes down over the mask.
        case clear
        /// Something needs a look: one brow up, eyes on the page.
        case attention
        /// Something failed: hat off, calm.
        case apology
        /// Off duty behind a locked door: eyes closed.
        case resting
    }

    let mood: Mood
    var size: CGFloat = 160
    /// Holds the pose. For serious moments, such as data at risk or payments.
    var isSerious = false
    /// Hat band with a pumpkin, worn while the Halloween theme is on.
    var wearsPumpkin = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
    @Environment(\.scenePhase) private var scenePhase
    @State private var isOnScreen = false

    private var isStill: Bool { reduceMotion || reduceDecorativeEffects || isSerious }

    var body: some View {
        let interval: Double = mood == .working ? 1.0 / 30.0 : 1.0 / 15.0
        TimelineView(.animation(minimumInterval: interval, paused: isStill || !isOnScreen || scenePhase != .active)) { timeline in
            CharacterFigure(
                pose: CharacterPose(mood: mood),
                wearsPumpkin: wearsPumpkin,
                gaze: mood == .working ? Self.gaze(at: isStill ? nil : timeline.date) : .zero,
                breath: isStill ? 0 : sin(timeline.date.timeIntervalSinceReferenceDate * 1.9),
                blink: isStill ? 1 : Self.blink(at: timeline.date.timeIntervalSinceReferenceDate)
            )
            .scaleEffect(size / 1_000, anchor: .topLeading)
            .frame(width: size, height: size * 0.86, alignment: .topLeading)
            .animation(isStill ? nil : .spring(response: 0.5, dampingFraction: 0.72), value: mood)
        }
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        .allowsHitTesting(false)
        // The message next to the character says what it means; the drawing adds nothing to it.
        .accessibilityHidden(true)
    }

    /// -1 to 1 on each axis. Standing still, it looks down at the page.
    private static func gaze(at date: Date?) -> CGPoint {
        guard let date else { return CGPoint(x: 0, y: 0.8) }
        let position = ReadingSweep.position(at: date)
        return CGPoint(x: position.x * 1.6 - 0.8, y: position.y * 1.3 - 0.3)
    }

    /// Eyes open almost always; a short blink every few seconds, sometimes double.
    private static func blink(at time: TimeInterval) -> Double {
        let cycle = time.truncatingRemainder(dividingBy: 9.2)
        for start in [3.1, 7.4, 7.72] where cycle >= start && cycle < start + 0.18 {
            return abs((cycle - start) / 0.09 - 1)
        }
        return 1
    }
}

/// Where the reading is on the page, from 0 to 1. The eyes and the light on the page share it.
enum ReadingSweep {
    static func position(at date: Date) -> CGPoint {
        let time = date.timeIntervalSinceReferenceDate
        let row = time.truncatingRemainder(dividingBy: 2.6) / 2.6
        // Down the page, then a smooth return to the top.
        let y = row < 0.86 ? row / 0.86 : 1 - (row - 0.86) / 0.14
        return CGPoint(x: 0.5 - cos(time * 5.2) / 2, y: y)
    }
}

struct CharacterPose: Equatable {
    var headTilt = 0.0
    var headDrop = 0.0
    var hatTilt = 0.0
    var hatDrop = 0.0
    var hatScale = 1.0
    /// Lower when the hat sits low, so the head never shows above it.
    var headTop = 244.0
    var face = CGSize.zero
    var left = EyeLids()
    var right = EyeLids()

    init(mood: MaskedCharacter.Mood) {
        switch mood {
        case .idle:
            break
        case .greeting:
            headTilt = 4
            hatTilt = -13
            hatDrop = -58
            left = EyeLids(top: 0.06, bottom: 0.22, arch: 0.62)
            right = EyeLids(top: 0.06, bottom: 0.22, arch: 0.62)
        case .apology:
            headDrop = 14
            hatTilt = 9
            hatDrop = 462
            hatScale = 0.6
            face = CGSize(width: 0, height: -34)
            left = EyeLids(top: 0.30, slant: -0.09)
            right = EyeLids(top: 0.30, slant: -0.09)
        case .resting:
            headTilt = 3
            headDrop = 12
            hatTilt = 2
            hatDrop = 34
            face = CGSize(width: 0, height: 14)
            left = EyeLids(top: 0.55, bottom: 0.36)
            right = EyeLids(top: 0.55, bottom: 0.36)
        case .listening:
            headTilt = -7
            hatTilt = -2
            face = CGSize(width: 14, height: -6)
        case .working:
            headDrop = 10
            left = EyeLids(top: 0.20)
            right = EyeLids(top: 0.20)
        case .clear:
            headDrop = 6
            hatTilt = 3
            hatDrop = 92
            headTop = 336
            left = EyeLids(top: 0.10, bottom: 0.26, arch: 0.62)
            right = EyeLids(top: 0.10, bottom: 0.26, arch: 0.62)
        case .attention:
            headTilt = 5
            hatTilt = 5
            hatDrop = -16
            face = CGSize(width: -8, height: 22)
            left = EyeLids(top: 0.30, slant: -0.07)
            right = EyeLids(scale: 1.16)
        }
    }
}

/// How far each lid covers the eye, as a share of its height.
struct EyeLids: Equatable {
    var top = 0.0
    var bottom = 0.0
    /// Raises the middle of the lower lid: a smiling eye.
    var arch = 0.0
    /// Lowers the top lid toward the nose: a doubtful eye.
    var slant = 0.0
    var scale = 1.0
}

private struct CharacterFigure: View {
    let pose: CharacterPose
    let wearsPumpkin: Bool
    let gaze: CGPoint
    let breath: Double
    let blink: Double

    private static let ink = Color(red: 0.02, green: 0.02, blue: 0.17)
    private static let hat = [
        Color(red: 0.98, green: 0.60, blue: 0.99), Color(red: 0.72, green: 0.27, blue: 0.99),
        Color(red: 0.33, green: 0.10, blue: 0.98), Color(red: 0.08, green: 0.12, blue: 0.97),
        Color(red: 0.08, green: 0.38, blue: 1.00), Color(red: 0.38, green: 0.84, blue: 1.00)
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            head
            features
                .offset(x: pose.face.width + gaze.x * 26, y: pose.face.height + gaze.y * 18)
                .mask(alignment: .topLeading) { HeadShape(top: pose.headTop).frame(width: 1_000, height: 860) }
            hatView
                .scaleEffect(pose.hatScale, anchor: UnitPoint(x: 0.5, y: 0.42))
                .rotationEffect(.degrees(pose.hatTilt), anchor: UnitPoint(x: 0.5, y: 0.42))
                .offset(y: pose.hatDrop + breath * 2)
        }
        .frame(width: 1_000, height: 860, alignment: .topLeading)
        .rotationEffect(.degrees(pose.headTilt + gaze.x * 1.5), anchor: UnitPoint(x: 0.5, y: 0.95))
        .offset(y: pose.headDrop - breath * 4)
    }

    private var head: some View {
        ZStack(alignment: .topLeading) {
            HeadShape(top: pose.headTop)
                .fill(LinearGradient(
                    colors: [.white, Color(red: 0.96, green: 0.95, blue: 0.99), Color(red: 0.72, green: 0.70, blue: 0.99)],
                    startPoint: UnitPoint(x: 0.35, y: 0.5), endPoint: UnitPoint(x: 0.62, y: 1.0)
                ))
            // Coloured light on both edges, as in the icon.
            HeadShape(top: pose.headTop)
                .fill(LinearGradient(
                    stops: [
                        .init(color: Color(red: 0.86, green: 0.55, blue: 0.99).opacity(0.45), location: 0.10),
                        .init(color: .clear, location: 0.30),
                        .init(color: .clear, location: 0.68),
                        .init(color: Color(red: 0.38, green: 0.42, blue: 0.99).opacity(0.75), location: 0.84)
                    ],
                    startPoint: .leading, endPoint: .trailing
                ))
        }
        .frame(width: 1_000, height: 860)
    }

    private var features: some View {
        ZStack(alignment: .topLeading) {
            MaskShape()
                .fill(RadialGradient(
                    colors: [Color(red: 0.14, green: 0.13, blue: 0.36), Self.ink, Self.ink],
                    center: UnitPoint(x: 0.24, y: 0.62), startRadius: 0, endRadius: 330
                ))
            eye(pose.left, x: 405, inner: 1)
            eye(pose.right, x: 674, inner: -1)
        }
        .frame(width: 1_000, height: 860, alignment: .topLeading)
    }

    private func eye(_ lids: EyeLids, x: CGFloat, inner: Double) -> some View {
        EyeShape(lids: EyeLids(
            top: 1 - (1 - lids.top) * max(blink, 0.08), bottom: lids.bottom * blink,
            arch: lids.arch * blink, slant: lids.slant * inner * blink, scale: lids.scale
        ))
        .fill(LinearGradient(colors: [Color(red: 0.84, green: 0.81, blue: 1), .white, .white], startPoint: .top, endPoint: .bottom))
        .frame(width: 128, height: 128)
        .offset(x: x - 64 + gaze.x * 16, y: 520 - 64 + gaze.y * 20)
    }

    private var hatView: some View {
        let sheen = LinearGradient(colors: Self.hat, startPoint: UnitPoint(x: 0.05, y: 0.5), endPoint: UnitPoint(x: 0.95, y: 0.5))
        return ZStack(alignment: .topLeading) {
            // Shade the hat casts on the head.
            BrimShape().fill(Self.ink.opacity(0.35)).offset(y: 16).blur(radius: 12)
                .mask(alignment: .topLeading) {
                    HeadShape(top: pose.headTop).frame(width: 1_000, height: 860).offset(y: -pose.hatDrop)
                }
            CrownShape().fill(LinearGradient(
                colors: [
                    Color(red: 0.97, green: 0.52, blue: 0.99), Color(red: 0.76, green: 0.27, blue: 0.98),
                    Color(red: 0.38, green: 0.08, blue: 0.97), Color(red: 0.06, green: 0.06, blue: 0.93),
                    Color(red: 0.08, green: 0.42, blue: 1), Color(red: 0.45, green: 0.86, blue: 1)
                ],
                startPoint: UnitPoint(x: 0.24, y: 0.14), endPoint: UnitPoint(x: 0.80, y: 0.30)
            ))
            // The far side of the crease: lit at the rim, dark in the fold, one surface with the crown.
            CreaseShape().fill(LinearGradient(
                stops: [
                    .init(color: Color(red: 0.40, green: 0.78, blue: 1), location: 0),
                    .init(color: Color(red: 0.10, green: 0.34, blue: 0.99), location: 0.45),
                    .init(color: Color(red: 0.03, green: 0.05, blue: 0.62), location: 1)
                ],
                startPoint: UnitPoint(x: 0.66, y: 0.03), endPoint: UnitPoint(x: 0.61, y: 0.19)
            ))
            .mask(LinearGradient(
                stops: [.init(color: .black, location: 0.56), .init(color: .clear, location: 0.72)],
                startPoint: .leading, endPoint: .trailing
            ))
            if wearsPumpkin { PumpkinBand() }
            BrimShape().fill(Color(red: 0.34, green: 0.07, blue: 0.94)).offset(y: 9)
            BrimShape().fill(sheen)
            BrimShape().stroke(
                LinearGradient(colors: [.white.opacity(0.9), .white.opacity(0), .white.opacity(0.35)], startPoint: .leading, endPoint: .trailing),
                lineWidth: 4
            )
        }
        .frame(width: 1_000, height: 860, alignment: .topLeading)
        .compositingGroup()
    }
}

private struct PumpkinBand: View {
    private let orange = Color(red: 0.98, green: 0.45, blue: 0.09)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(Color(red: 0.10, green: 0.04, blue: 0.16))
                .frame(width: 1_000, height: 100).offset(y: 196)
                .mask(alignment: .topLeading) { CrownShape().frame(width: 1_000, height: 860) }
            ZStack {
                Capsule().fill(Color(red: 0.24, green: 0.55, blue: 0.24)).frame(width: 14, height: 34).offset(y: -56)
                HStack(spacing: -34) { ForEach(0..<3, id: \.self) { _ in Ellipse().fill(orange).overlay(Ellipse().stroke(.black.opacity(0.18), lineWidth: 4)) } }
                    .frame(width: 132, height: 100)
                HStack(spacing: 26) { ForEach(0..<2, id: \.self) { _ in PumpkinEye().frame(width: 24, height: 22) } }.offset(y: -12)
                Capsule().frame(width: 62, height: 13).offset(y: 22)
            }
            .foregroundStyle(Color(red: 0.10, green: 0.04, blue: 0.05))
            .frame(width: 132, height: 120)
            .offset(x: 434, y: 176)
        }
    }
}

private struct PumpkinEye: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines([CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)])
            path.closeSubpath()
        }
    }
}

// MARK: - Outlines, traced from the icon (its vertical origin is 100 points higher)

private struct HeadShape: Shape {
    var top: Double
    var animatableData: Double {
        get { top }
        set { top = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: CGRect(x: 158, y: top, width: 672, height: 808 - top), cornerSize: CGSize(width: 150, height: 150), style: .continuous)
        path.addEllipse(in: CGRect(x: 111, y: 460, width: 136, height: 136))
        return path
    }
}

private struct MaskShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 268, y: 352))
        path.addCurve(to: CGPoint(x: 227, y: 490), control1: CGPoint(x: 236, y: 362), control2: CGPoint(x: 225, y: 440))
        path.addCurve(to: CGPoint(x: 385, y: 651), control1: CGPoint(x: 230, y: 585), control2: CGPoint(x: 295, y: 651))
        path.addCurve(to: CGPoint(x: 542, y: 592), control1: CGPoint(x: 465, y: 651), control2: CGPoint(x: 495, y: 592))
        path.addCurve(to: CGPoint(x: 684, y: 647), control1: CGPoint(x: 588, y: 592), control2: CGPoint(x: 612, y: 647))
        path.addCurve(to: CGPoint(x: 834, y: 490), control1: CGPoint(x: 775, y: 645), control2: CGPoint(x: 834, y: 575))
        path.addCurve(to: CGPoint(x: 790, y: 352), control1: CGPoint(x: 834, y: 420), control2: CGPoint(x: 822, y: 362))
        // Hidden under the brim until the hat comes off.
        path.addCurve(to: CGPoint(x: 268, y: 352), control1: CGPoint(x: 650, y: 372), control2: CGPoint(x: 410, y: 372))
        path.closeSubpath()
        return path
    }
}

private struct BrimShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 207, y: 262))
        path.addCurve(to: CGPoint(x: 793, y: 262), control1: CGPoint(x: 350, y: 302), control2: CGPoint(x: 650, y: 302))
        path.addCurve(to: CGPoint(x: 952, y: 330), control1: CGPoint(x: 870, y: 284), control2: CGPoint(x: 940, y: 312))
        path.addCurve(to: CGPoint(x: 500, y: 398), control1: CGPoint(x: 966, y: 358), control2: CGPoint(x: 760, y: 398))
        path.addCurve(to: CGPoint(x: 45, y: 330), control1: CGPoint(x: 240, y: 398), control2: CGPoint(x: 30, y: 358))
        path.addCurve(to: CGPoint(x: 207, y: 262), control1: CGPoint(x: 58, y: 312), control2: CGPoint(x: 130, y: 284))
        path.closeSubpath()
        return path
    }
}

private struct CrownShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 205, y: 268))
        path.addCurve(to: CGPoint(x: 400, y: 36), control1: CGPoint(x: 265, y: 130), control2: CGPoint(x: 315, y: 36))
        path.addCurve(to: CGPoint(x: 528, y: 89), control1: CGPoint(x: 450, y: 36), control2: CGPoint(x: 488, y: 64))
        path.addCurve(to: CGPoint(x: 670, y: 32), control1: CGPoint(x: 570, y: 62), control2: CGPoint(x: 620, y: 32))
        path.addCurve(to: CGPoint(x: 795, y: 268), control1: CGPoint(x: 735, y: 32), control2: CGPoint(x: 752, y: 120))
        path.addCurve(to: CGPoint(x: 205, y: 268), control1: CGPoint(x: 650, y: 304), control2: CGPoint(x: 350, y: 304))
        path.closeSubpath()
        return path
    }
}

private struct CreaseShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 528, y: 89))
        path.addCurve(to: CGPoint(x: 670, y: 32), control1: CGPoint(x: 570, y: 62), control2: CGPoint(x: 620, y: 32))
        path.addCurve(to: CGPoint(x: 757, y: 150), control1: CGPoint(x: 722, y: 32), control2: CGPoint(x: 744, y: 90))
        path.addCurve(to: CGPoint(x: 528, y: 89), control1: CGPoint(x: 680, y: 172), control2: CGPoint(x: 590, y: 130))
        path.closeSubpath()
        return path
    }
}

private struct EyeShape: Shape {
    var lids: EyeLids

    var animatableData: AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, AnimatablePair<Double, Double>>> {
        get { .init(.init(lids.top, lids.bottom), .init(lids.arch, .init(lids.slant, lids.scale))) }
        set {
            lids.top = newValue.first.first
            lids.bottom = newValue.first.second
            lids.arch = newValue.second.first
            lids.slant = newValue.second.second.first
            lids.scale = newValue.second.second.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let radius = rect.width / 2 * lids.scale
        let steps = 32
        var upper: [CGPoint] = [], lower: [CGPoint] = []
        for step in 0...steps {
            let u = -cos(Double(step) / Double(steps) * .pi)
            let half = (1 - u * u).squareRoot()
            let lidTop = -1 + 2 * lids.top + lids.slant * u * 2
            let lidBottom = 1 - 2 * lids.bottom - lids.arch * (1 - u * u)
            let top = max(-half, min(lidTop, half)), bottom = min(half, max(lidBottom, -half))
            let x = rect.midX + u * radius
            upper.append(CGPoint(x: x, y: rect.midY + min(top, max(bottom, top)) * radius))
            lower.append(CGPoint(x: x, y: rect.midY + max(bottom, top) * radius))
        }
        var path = Path()
        path.addLines(upper + lower.reversed())
        path.closeSubpath()
        return path
    }
}

// MARK: - Presence

/// How much of the character people want to see. It never changes what the app says or does.
enum CharacterPresence: String, CaseIterable {
    case full
    /// Only while it works or has something to tell.
    case discreet
    case hidden

    static let key = "shield.character.presence"

    func shows(_ mood: MaskedCharacter.Mood) -> Bool {
        switch (self, mood) {
        case (.hidden, _), (.discreet, .idle), (.discreet, .greeting), (.discreet, .resting), (.discreet, .listening): false
        default: true
        }
    }
}

/// The character where the person's presence setting allows it, otherwise `fallback`.
struct CharacterSpot<Fallback: View>: View {
    let mood: MaskedCharacter.Mood
    var size: CGFloat = 120
    var isSerious = false
    /// Dedicated launch, lock, and security gates keep the character visible in `.discreet` mode.
    var alwaysUnlessHidden = false
    @ViewBuilder var fallback: Fallback

    @AppStorage(CharacterPresence.key) private var presence = CharacterPresence.full

    private var isVisible: Bool {
        alwaysUnlessHidden ? presence != .hidden : presence.shows(mood)
    }

    var body: some View {
        if isVisible {
            MaskedCharacter(
                mood: mood, size: size, isSerious: isSerious,
                wearsPumpkin: ShieldTheme.activeThemeID == .halloween2026
            )
        } else {
            fallback
        }
    }
}
