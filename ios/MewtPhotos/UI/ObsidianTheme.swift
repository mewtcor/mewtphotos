// Visual theme system for Mewt Photos: Obsidian (dark glass) & Boreal (Alpine Sky & Seafoam Emerald).
// Pure SwiftUI; must never import Photos or PhotosUI (enforced by ci.yml).
import SwiftUI

// MARK: - App Theme

public enum MewtTheme: String, CaseIterable, Identifiable {
    case obsidian
    case boreal
    case borealNight

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .obsidian: return "Obsidian"
        case .boreal: return "Boreal"
        case .borealNight: return "Boreal Night"
        }
    }

    public var subtitle: String {
        switch self {
        case .obsidian: return "Dark glass"
        case .boreal: return "Alpine sky"
        case .borealNight: return "Aurora night"
        }
    }

    public var colorScheme: ColorScheme {
        switch self {
        case .obsidian, .borealNight: return .dark
        case .boreal: return .light
        }
    }

    public var swatchBackground: Color {
        switch self {
        case .obsidian: return Color(hex: 0x0A0A0F)
        case .boreal: return Color(hex: 0xEFF5F8)
        case .borealNight: return Color(hex: 0x122B48)
        }
    }

    public var swatchAccent: Color {
        switch self {
        case .obsidian: return Color(hex: 0x38BDF8)
        case .boreal: return Color(hex: 0x34D399)
        case .borealNight: return Color(hex: 0x68EBBD)
        }
    }

    public func palette(accent: MewtAccent) -> MewtThemePalette {
        switch self {
        case .obsidian:
            return MewtThemePalette(
                isLight: false,
                background: Color(hex: 0x0A0A0F),
                backgroundGlow: accent.glow,
                cardFill: Color.white.opacity(0.04),
                cardUseMaterial: true,
                cardShadow: .clear,
                surface: Color.white.opacity(0.04),
                surfaceInner: Color.white.opacity(0.03),
                surfaceControl: Color.white.opacity(0.06),
                surfaceSelected: Color.white.opacity(0.10),
                surfaceHover: Color.white.opacity(0.07),
                surfaceSolid: Color(hex: 0x12121A),
                sheetBackground: Color(hex: 0x14141D),
                dockFill: Color(hex: 0x12121A, alpha: 0.84),
                dockBorder: Color.white.opacity(0.11),
                dockShadow: Color.black.opacity(0.55),
                border: Color.white.opacity(0.08),
                borderStrong: Color.white.opacity(0.14),
                trackBackground: Color.white.opacity(0.09),
                textPrimary: Color(hex: 0xF8FAFC),
                textSecondary: Color(hex: 0x94A3B8),
                textMuted: Color(hex: 0x64748B),
                accentColor: accent.color,
                accentForeground: accent.foreground,
                accentSoftFill: accent.softFill,
                accentGlow: accent.glow,
                ctaFill: accent.color,
                ctaForeground: accent.foreground,
                ctaLip: nil,
                ctaShadow: accent.glow,
                ok: Color(hex: 0x34D399),
                okDot: Color(hex: 0x34D399),
                okSoft: Color(hex: 0x34D399, alpha: 0.12),
                warn: Color(hex: 0xFBBF24),
                warnDot: Color(hex: 0xFBBF24),
                warnSoft: Color(hex: 0xFBBF24, alpha: 0.13),
                err: Color(hex: 0xFB7185),
                errDot: Color(hex: 0xFB7185),
                errSoft: Color(hex: 0xFB7185, alpha: 0.13)
            )
        case .boreal:
            // Boreal — Alpine Sky & Seafoam Emerald
            return MewtThemePalette(
                isLight: true,
                background: Color(hex: 0xEFF5F8),
                backgroundGlow: Color(hex: 0x7DC8FF, alpha: 0.34),
                cardFill: Color(hex: 0xFFFFFF),
                cardUseMaterial: false,
                cardShadow: Color(hex: 0x102033, alpha: 0.06),
                surface: Color(hex: 0xFFFFFF),
                surfaceInner: Color(hex: 0xE5EFF6),
                surfaceControl: Color(hex: 0xE5EFF6),
                surfaceSelected: Color(hex: 0xFFFFFF),
                surfaceHover: Color(hex: 0xDCEAF4),
                surfaceSolid: Color(hex: 0xFFFFFF),
                sheetBackground: Color(hex: 0xEFF5F8),
                dockFill: Color.white.opacity(0.88),
                dockBorder: Color(hex: 0xD6E2EC),
                dockShadow: Color(hex: 0x102033, alpha: 0.12),
                border: Color(hex: 0xD6E2EC),
                borderStrong: Color(hex: 0xC4D5E3),
                trackBackground: Color(hex: 0xDCE7F0),
                textPrimary: Color(hex: 0x102237),
                textSecondary: Color(hex: 0x51667D),
                textMuted: Color(hex: 0x51667D),
                accentColor: Color(hex: 0x1E63B0),
                accentForeground: Color(hex: 0xFFFFFF),
                accentSoftFill: Color(hex: 0xE3F0FF),
                accentGlow: Color(hex: 0x2B7FFF, alpha: 0.16),
                ctaFill: Color(hex: 0x30D5A0),
                ctaForeground: Color(hex: 0x08231B),
                ctaLip: Color(hex: 0x0D845C, alpha: 0.42),
                ctaShadow: Color(hex: 0x0D845C, alpha: 0.20),
                ok: Color(hex: 0x0F7A53),
                okDot: Color(hex: 0x10B981),
                okSoft: Color(hex: 0xD9F7EC),
                warn: Color(hex: 0xB45309),
                warnDot: Color(hex: 0xF59E0B),
                warnSoft: Color(hex: 0xFEF3C7),
                err: Color(hex: 0xCF1F42),
                errDot: Color(hex: 0xF43F5E),
                errSoft: Color(hex: 0xFFE4E6)
            )
        case .borealNight:
            return MewtThemePalette(
                isLight: false,
                background: Color(hex: 0x0B1627),
                backgroundGlow: Color(hex: 0x1B3550, alpha: 0.55),
                cardFill: Color(hex: 0x20334D, alpha: 0.94),
                cardUseMaterial: true,
                cardShadow: Color.black.opacity(0.18),
                surface: Color(hex: 0x20334D, alpha: 0.94),
                surfaceInner: Color(hex: 0x243B59),
                surfaceControl: Color(hex: 0x20334D),
                surfaceSelected: Color(hex: 0x344C6A),
                surfaceHover: Color(hex: 0x2B4260),
                surfaceSolid: Color(hex: 0x14243B),
                sheetBackground: Color(hex: 0x14243B),
                dockFill: Color(hex: 0x20334D, alpha: 0.94),
                dockBorder: Color(hex: 0x9AB6DC, alpha: 0.21),
                dockShadow: Color.black.opacity(0.3),
                border: Color(hex: 0x9AB6DC, alpha: 0.21),
                borderStrong: Color(hex: 0x405776),
                trackBackground: Color(hex: 0x2B3B57),
                textPrimary: Color(hex: 0xEFF7FF),
                textSecondary: Color(hex: 0xB4C5DF),
                textMuted: Color(hex: 0x91A6C3),
                accentColor: Color(hex: 0x89C7FF),
                accentForeground: Color(hex: 0x102237),
                accentSoftFill: Color(hex: 0x243B59),
                accentGlow: Color(hex: 0x499CEB, alpha: 0.16),
                ctaFill: Color(hex: 0x68EBBD),
                ctaForeground: Color(hex: 0x08231B),
                ctaLip: Color(hex: 0x0D845C, alpha: 0.42),
                ctaShadow: Color(hex: 0x0D845C, alpha: 0.20),
                ok: Color(hex: 0x68EBBD),
                okDot: Color(hex: 0x4BDFA7),
                okSoft: Color(hex: 0x173F3C),
                warn: Color(hex: 0xFFCE80),
                warnDot: Color(hex: 0xF59E0B),
                warnSoft: Color(hex: 0x493A28),
                err: Color(hex: 0xFFA7AB),
                errDot: Color(hex: 0xF43F5E),
                errSoft: Color(hex: 0x492B39)
            )
        }
    }
}

public struct MewtThemePalette: Equatable, Sendable {
    public let isLight: Bool
    public let background: Color
    public let backgroundGlow: Color
    public let cardFill: Color
    public let cardUseMaterial: Bool
    public let cardShadow: Color
    public let surface: Color
    public let surfaceInner: Color
    public let surfaceControl: Color
    public let surfaceSelected: Color
    public let surfaceHover: Color
    public let surfaceSolid: Color
    public let sheetBackground: Color
    public let dockFill: Color
    public let dockBorder: Color
    public let dockShadow: Color
    public let border: Color
    public let borderStrong: Color
    public let trackBackground: Color

    public let textPrimary: Color
    public let textSecondary: Color
    public let textMuted: Color

    public let accentColor: Color
    public let accentForeground: Color
    public let accentSoftFill: Color
    public let accentGlow: Color

    public let ctaFill: Color
    public let ctaForeground: Color
    public let ctaLip: Color?
    public let ctaShadow: Color

    public let ok: Color
    public let okDot: Color
    public let okSoft: Color
    public let warn: Color
    public let warnDot: Color
    public let warnSoft: Color
    public let err: Color
    public let errDot: Color
    public let errSoft: Color
}

private struct MewtThemePaletteKey: EnvironmentKey {
    static let defaultValue: MewtThemePalette = MewtTheme.obsidian.palette(accent: .cyan)
}

public extension EnvironmentValues {
    var mewtTheme: MewtThemePalette {
        get { self[MewtThemePaletteKey.self] }
        set { self[MewtThemePaletteKey.self] = newValue }
    }
}

// MARK: - Accent Theme (used by Obsidian)

public enum MewtAccent: String, CaseIterable, Identifiable {
    case cyan
    case amber

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cyan: return "Cyan"
        case .amber: return "Amber"
        }
    }

    public var color: Color {
        switch self {
        case .cyan: return Color(hex: 0x38BDF8)
        case .amber: return Color(hex: 0xF59E0B)
        }
    }

    public var foreground: Color {
        switch self {
        case .cyan: return Color(hex: 0x04121C)
        case .amber: return Color(hex: 0x1C1102)
        }
    }

    public var softFill: Color {
        color.opacity(0.14)
    }

    public var glow: Color {
        color.opacity(0.24)
    }
}

// MARK: - Obsidian Palette & Motion (static defaults kept for legacy callers)

public enum ObsidianPalette {
    public static let background = Color(hex: 0x0A0A0F)
    public static let surface = Color.white.opacity(0.04)
    public static let surfaceHover = Color.white.opacity(0.07)
    public static let surfaceSolid = Color(hex: 0x12121A)
    public static let sheetBackground = Color(hex: 0x14141D)
    public static let border = Color.white.opacity(0.08)
    public static let borderStrong = Color.white.opacity(0.14)

    public static let textPrimary = Color(hex: 0xF8FAFC)
    public static let textSecondary = Color(hex: 0x94A3B8)
    public static let textMuted = Color(hex: 0x64748B)

    public static let ok = Color(hex: 0x34D399)
    public static let okSoft = Color(hex: 0x34D399).opacity(0.12)
    public static let warn = Color(hex: 0xFBBF24)
    public static let warnSoft = Color(hex: 0xFBBF24).opacity(0.12)
    public static let err = Color(hex: 0xFB7185)
    public static let errSoft = Color(hex: 0xFB7185).opacity(0.12)

    public static let smoothCurve = Animation.timingCurve(0.16, 1.0, 0.3, 1.0, duration: 0.30)
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

// MARK: - Background & Card Surfaces

struct MewtBackground: View {
    let appearance: MewtTheme
    let glowOpacity: Double
    let isBusy: Bool
    @Environment(\.mewtTheme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if appearance != .obsidian {
                LinearGradient(
                    colors: theme.isLight
                        ? [Color(hex: 0xE0EFFA), Color(hex: 0xF3F8FC)]
                        : [Color(hex: 0x122B48), Color(hex: 0x0B1627)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay { aurora }
                .ignoresSafeArea()
            } else {
                theme.background.ignoresSafeArea()
                RadialGradient(
                    colors: [theme.backgroundGlow, .clear],
                    center: .topTrailing,
                    startRadius: 10,
                    endRadius: 280
                )
                .ignoresSafeArea()
                aurora.ignoresSafeArea()
            }
        }
        .allowsHitTesting(false)
    }

    private var aurora: some View {
        BorealAurora(isNight: !theme.isLight, isBusy: isBusy, isMoving: scenePhase == .active && !reduceMotion)
            .opacity(glowOpacity)
            .animation(reduceMotion ? nil : .easeInOut(duration: 1.4), value: glowOpacity)
    }
}

/// Three soft bands drifting behind the folder. Gradients rather than live blurs, because this runs for as
/// long as a backup does.
private struct BorealAurora: View {
    let isNight: Bool
    let isBusy: Bool
    let isMoving: Bool
    /// Half cycles of 15 seconds, banked so that a change of speed never makes the bands jump.
    @State private var banked: Double = 0
    @State private var since = Date()
    @State private var rate: Double = 0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !isMoving)) { context in
            bands(at: travel(at: context.date))
        }
        .onAppear { retune() }
        .onChange(of: isMoving) { _, _ in retune() }
        .onChange(of: isBusy) { _, _ in retune() }
        .onDisappear {
            banked = travel(at: Date())
            rate = 0
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func travel(at date: Date) -> Double {
        banked + max(0, date.timeIntervalSince(since)) * rate
    }

    private func retune() {
        let now = Date()
        banked = travel(at: now)
        since = now
        rate = isMoving ? (isBusy ? 2.8 : 1) / 15 : 0
    }

    private func bands(at travel: Double) -> some View {
        ZStack {
            band(isNight ? 0x4FE7CE : 0x8EEED4, width: 620, height: 230, x: -65, y: -90, tilt: -18,
                 progress: ease(travel))
            band(isNight ? 0x8A6BEA : 0xB7ADFF, width: 520, height: 200, x: 90, y: -10, tilt: 16,
                 progress: ease(1 - travel - 0.67))
            band(isNight ? 0x499CEB : 0x75CAFF, width: 540, height: 200, x: -60, y: 75, tilt: -12,
                 progress: ease(travel + 0.4))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .offset(y: 130)
    }

    /// 0 to 1 and back, easing at both ends.
    private func ease(_ travel: Double) -> Double {
        (1 - cos(Double.pi * travel)) / 2
    }

    private func band(_ hex: UInt32, width: CGFloat, height: CGFloat, x: CGFloat, y: CGFloat,
                      tilt: Double, progress: Double) -> some View {
        let p = CGFloat(progress)
        return Ellipse()
            .fill(EllipticalGradient(colors: [Color(hex: hex, alpha: 0.6), Color(hex: hex, alpha: 0)],
                                     center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5))
            .frame(width: width, height: height)
            .scaleEffect(x: 1, y: 0.84 + 0.46 * p)
            .rotationEffect(.degrees(tilt - 14 + 28 * progress))
            .offset(x: x - 48 + 96 * p, y: y + 28 - 45 * p)
    }
}

public struct GlassCard<Content: View>: View {
    let activeGlow: Color?
    let borderTint: Color?
    let cornerRadius: CGFloat
    let padding: CGFloat
    @ViewBuilder let content: () -> Content
    @Environment(\.mewtTheme) private var theme

    public init(
        activeGlow: Color? = nil,
        borderTint: Color? = nil,
        cornerRadius: CGFloat = 20,
        padding: CGFloat = 16,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.activeGlow = activeGlow
        self.borderTint = borderTint
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.content = content
    }

    private var strokeColor: Color {
        if let borderTint { return borderTint }
        if !theme.isLight && activeGlow != nil {
            return Color.white.opacity(0.12)
        }
        return theme.border
    }

    public var body: some View {
        content()
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(theme.cardFill)
                    if theme.cardUseMaterial {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(.ultraThinMaterial)
                            .opacity(0.28)
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(strokeColor, lineWidth: 1)
            )
            .shadow(
                color: theme.isLight ? theme.cardShadow : (activeGlow ?? .clear),
                radius: theme.isLight ? 16 : 22,
                x: 0,
                y: theme.isLight ? 6 : 10
            )
    }
}

// MARK: - Quick Action Pill

/// A row that stacks its contents at the accessibility text sizes, so labels are not squeezed.
struct AdaptiveRow<Content: View>: View {
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat? = nil
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: spacing, content: content)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: alignment, spacing: spacing, content: content)
        }
    }
}

public struct QuickActionPill: View {
    let title: String
    let systemImage: String
    let accent: MewtAccent
    let isPrimary: Bool
    let isDisabled: Bool
    let badgeCount: Int
    let action: () -> Void
    @Environment(\.mewtTheme) private var theme

    public init(
        title: String,
        systemImage: String,
        accent: MewtAccent,
        isPrimary: Bool = false,
        isDisabled: Bool = false,
        badgeCount: Int = 0,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.accent = accent
        self.isPrimary = isPrimary
        self.isDisabled = isDisabled
        self.badgeCount = badgeCount
        self.action = action
    }

    private var badgeText: String {
        badgeCount > 999 ? "999+" : "\(badgeCount)"
    }

    public var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 6) {
                    Image(systemName: systemImage)
                        .font(.callout.weight(.semibold))
                    Text(title)
                        .font(.footnote.weight(isPrimary ? .bold : .medium))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 52)
                .padding(.vertical, 8)
                .padding(.horizontal, 6)
                .foregroundStyle(isPrimary ? theme.ctaForeground : theme.textSecondary)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isPrimary ? theme.ctaFill : theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(isPrimary ? .clear : theme.border, lineWidth: 1)
                )
                .shadow(
                    color: isPrimary ? (theme.ctaLip ?? theme.ctaShadow) : (theme.isLight ? theme.cardShadow : .clear),
                    radius: (isPrimary && theme.ctaLip != nil) ? 0 : (isPrimary ? 14 : 8),
                    x: 0,
                    y: (isPrimary && theme.ctaLip != nil) ? 3 : (isPrimary ? 6 : 3)
                )

                if badgeCount > 0 && !isDisabled {
                    Text(badgeText)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0x1C1102))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(theme.warnDot))
                        .overlay(Capsule().stroke(theme.background, lineWidth: 1.5))
                        .offset(x: 4, y: -5)
                }
            }
            .opacity(isDisabled ? 0.35 : 1.0)
        }
        .buttonStyle(ScalePressButtonStyle())
        .disabled(isDisabled)
    }
}

public struct ScalePressButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(ObsidianPalette.smoothCurve, value: configuration.isPressed)
    }
}

struct SegmentedCoverageBar: View {
    let backedUpCount: Int
    let totalCount: Int
    let pendingCount: Int
    let failedCount: Int
    let known: Bool
    let isBackingUp: Bool
    let pulseActive: Bool
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        GeometryReader { geo in
            let innerWidth = max(0, geo.size.width - 4)
            let hasPending = known && pendingCount > 0
            let hasFailed = known && failedCount > 0
            let hasSynced = known && backedUpCount > 0 && totalCount > 0
            let gap: CGFloat = 2

            let segmentCount = (hasSynced ? 1 : 0) + (hasPending ? 1 : 0) + (hasFailed ? 1 : 0)
            let totalGaps = CGFloat(max(0, segmentCount - 1)) * gap
            let usableWidth = max(0, innerWidth - totalGaps)

            let fractions = computeWidths(
                usableWidth: usableWidth,
                hasSynced: hasSynced,
                hasPending: hasPending,
                hasFailed: hasFailed
            )

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(theme.trackBackground)

                if known && totalCount > 0 {
                    if !hasPending && !hasFailed {
                        Capsule()
                            .fill(theme.okDot)
                            .frame(width: innerWidth)
                            .padding(2)
                    } else {
                        HStack(spacing: gap) {
                            if hasSynced && fractions.synced > 0 {
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(isBackingUp ? theme.accentColor : theme.accentColor.opacity(0.92))
                                    .frame(width: fractions.synced)
                            }
                            if hasPending && fractions.pending > 0 {
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(theme.warnDot)
                                    .opacity(isBackingUp ? (pulseActive ? 0.55 : 1.0) : 1.0)
                                    .frame(width: fractions.pending)
                            }
                            if hasFailed && fractions.failed > 0 {
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(theme.errDot)
                                    .frame(width: fractions.failed)
                            }
                        }
                        .clipShape(Capsule())
                        .padding(2)
                    }
                }
            }
            .animation(ObsidianPalette.smoothCurve, value: backedUpCount)
            .animation(ObsidianPalette.smoothCurve, value: failedCount)
        }
        .frame(height: 11)
    }

    private func computeWidths(
        usableWidth: CGFloat,
        hasSynced: Bool,
        hasPending: Bool,
        hasFailed: Bool
    ) -> (synced: CGFloat, pending: CGFloat, failed: CGFloat) {
        guard usableWidth > 0, totalCount > 0 else { return (0, 0, 0) }

        let total = Double(totalCount)
        let rawPending = hasPending ? CGFloat(Double(pendingCount) / total) * usableWidth : 0
        let rawFailed = hasFailed ? CGFloat(Double(failedCount) / total) * usableWidth : 0

        // Guarantee a minimum visible tail for pending / failed items so 1-3 items never vanish.
        let minTail = max(22, usableWidth * 0.11)
        var pendingW = hasPending ? max(rawPending, minTail) : 0
        var failedW = hasFailed ? max(rawFailed, minTail) : 0

        let maxAlertBudget = hasSynced ? usableWidth * 0.45 : usableWidth
        let alertSum = pendingW + failedW
        if alertSum > maxAlertBudget && alertSum > 0 {
            let scale = maxAlertBudget / alertSum
            pendingW *= scale
            failedW *= scale
        }

        let syncedW = hasSynced ? max(0, usableWidth - pendingW - failedW) : 0
        return (syncedW, pendingW, failedW)
    }
}

// MARK: - Transfer Rate Sparkline

public struct TransferSparkline: View {
    let samples: [Double]
    let accent: MewtAccent
    @Environment(\.mewtTheme) private var theme

    public init(samples: [Double], accent: MewtAccent) {
        self.samples = samples
        self.accent = accent
    }

    public var body: some View {
        GeometryReader { geo in
            let vals = samples.isEmpty ? [0.0, 0.0] : samples
            let maxVal = max(vals.max() ?? 10, 10)
            let minVal = min(vals.min() ?? 0, 0)
            let range = max(maxVal - minVal, 1)
            let w = geo.size.width
            let h = geo.size.height

            let points: [CGPoint] = vals.enumerated().map { idx, v in
                let x = vals.count > 1 ? CGFloat(idx) / CGFloat(vals.count - 1) * w : w
                let y = h - CGFloat((v - minVal) / range) * (h - 6) - 3
                return CGPoint(x: x, y: y)
            }

            ZStack {
                Path { path in
                    guard let first = points.first, let last = points.last else { return }
                    path.move(to: CGPoint(x: first.x, y: h))
                    for pt in points { path.addLine(to: pt) }
                    path.addLine(to: CGPoint(x: last.x, y: h))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [theme.accentColor.opacity(0.28), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    for pt in points.dropFirst() { path.addLine(to: pt) }
                }
                .stroke(theme.accentColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                if let last = points.last {
                    Circle()
                        .fill(theme.accentColor)
                        .frame(width: 6, height: 6)
                        .position(last)
                        .shadow(color: theme.accentColor, radius: 5)
                }
            }
        }
        .frame(height: 36)
    }
}

// MARK: - Floating Glassmorphic Dock

public enum MewtTab: String, CaseIterable, Identifiable {
    case backup
    case library
    case server

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .backup: return "Backup"
        case .library: return "Library"
        case .server: return "Server"
        }
    }

    public var icon: String {
        switch self {
        case .backup: return "arrow.up.circle"
        case .library: return "photo.on.rectangle.angled"
        case .server: return "server.rack"
        }
    }
}

public struct FloatingGlassDock: View {
    @Binding var selectedTab: MewtTab
    let accent: MewtAccent
    @Environment(\.mewtTheme) private var theme

    public init(selectedTab: Binding<MewtTab>, accent: MewtAccent) {
        self._selectedTab = selectedTab
        self.accent = accent
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(MewtTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(ObsidianPalette.smoothCurve) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.title3.weight(isSelected ? .semibold : .regular))
                        Text(tab.title)
                            .font(.caption.weight(isSelected ? .semibold : .medium))
                    }
                    .foregroundStyle(isSelected ? theme.accentColor : theme.textMuted)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(isSelected ? (theme.isLight ? theme.surfaceInner : Color.white.opacity(0.08)) : .clear)
                    )
                    .overlay(alignment: .bottom) {
                        if isSelected {
                            Capsule()
                                .fill(theme.isLight ? theme.ctaFill : theme.accentColor)
                                .frame(width: 18, height: 2.5)
                                .shadow(color: (theme.isLight ? theme.ctaFill : theme.accentColor).opacity(0.6), radius: 5)
                                .offset(y: -2)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(theme.dockFill)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(theme.dockBorder, lineWidth: 1)
        )
        .shadow(color: theme.dockShadow, radius: theme.isLight ? 18 : 24, x: 0, y: theme.isLight ? 8 : 12)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        // Fade scrolled rows out behind the dock so none show below it.
        .background {
            LinearGradient(stops: [.init(color: theme.background.opacity(0), location: 0),
                                   .init(color: theme.background, location: 0.5)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
        }
    }
}
