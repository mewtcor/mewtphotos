// Visual theme system for Mewt Photos: Obsidian (dark glass) & Boreal (Alpine Sky & Seafoam Emerald).
// Pure SwiftUI; must never import Photos or PhotosUI (enforced by ci.yml).
import SwiftUI

// MARK: - App Theme

public enum MewtTheme: String, CaseIterable, Identifiable {
    case obsidian
    case boreal

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .obsidian: return "Obsidian"
        case .boreal: return "Boreal"
        }
    }

    public var subtitle: String {
        switch self {
        case .obsidian: return "Dark glass"
        case .boreal: return "Alpine sky"
        }
    }

    public var colorScheme: ColorScheme {
        switch self {
        case .obsidian: return .dark
        case .boreal: return .light
        }
    }

    public var swatchBackground: Color {
        switch self {
        case .obsidian: return Color(hex: 0x0A0A0F)
        case .boreal: return Color(hex: 0xEFF5F8)
        }
    }

    public var swatchAccent: Color {
        switch self {
        case .obsidian: return Color(hex: 0x38BDF8)
        case .boreal: return Color(hex: 0x34D399)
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
                textPrimary: Color(hex: 0x102033),
                textSecondary: Color(hex: 0x5A6D82),
                textMuted: Color(hex: 0x7C8FA4),
                accentColor: Color(hex: 0x2B7FFF),
                accentForeground: Color(hex: 0xFFFFFF),
                accentSoftFill: Color(hex: 0xE3F0FF),
                accentGlow: Color(hex: 0x2B7FFF, alpha: 0.16),
                ctaFill: Color(hex: 0x34D399),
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

public struct ObsidianBackground: View {
    let accent: MewtAccent
    @Environment(\.mewtTheme) private var theme

    public init(accent: MewtAccent) {
        self.accent = accent
    }

    public var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            RadialGradient(
                colors: [theme.backgroundGlow, .clear],
                center: theme.isLight ? .top : .topTrailing,
                startRadius: 10,
                endRadius: theme.isLight ? 360 : 280
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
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
                        .font(.system(size: 16, weight: .semibold))
                    Text(title)
                        .font(.system(size: 11, weight: isPrimary ? .bold : .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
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

// MARK: - Option A: Segmented Coverage Status Hero

public struct CoverageStatusHero: View {
    let backedUpCount: Int
    let totalCount: Int
    let failedCount: Int
    let known: Bool
    let isBackingUp: Bool
    let isRecounting: Bool
    let subtitle: String
    @Environment(\.mewtTheme) private var theme
    @State private var pulseActive: Bool = false

    public init(
        backedUpCount: Int,
        totalCount: Int,
        failedCount: Int,
        known: Bool,
        isBackingUp: Bool,
        isRecounting: Bool,
        subtitle: String
    ) {
        self.backedUpCount = backedUpCount
        self.totalCount = totalCount
        self.failedCount = failedCount
        self.known = known
        self.isBackingUp = isBackingUp
        self.isRecounting = isRecounting
        self.subtitle = subtitle
    }

    private var remainingCount: Int {
        guard known else { return totalCount }
        return max(0, totalCount - backedUpCount)
    }

    private var pendingOnlyCount: Int {
        max(0, remainingCount - failedCount)
    }

    private var isFullySynced: Bool {
        known && totalCount > 0 && remainingCount == 0 && failedCount == 0 && !isBackingUp
    }

    /// Never rounds up to 100% while any item remains unbacked-up.
    public static func formattedPercentage(backedUp: Int, total: Int) -> String {
        guard total > 0 else { return "—" }
        if backedUp >= total { return "100%" }
        let raw = (Double(max(0, backedUp)) / Double(total)) * 100.0
        if raw >= 99.0 {
            let floored = min(99.9, floor(raw * 10.0) / 10.0)
            return String(format: "%.1f%%", floored)
        }
        return "\(Int(floor(raw)))%"
    }

    private var percentageText: String {
        guard known, totalCount > 0 else { return "—" }
        return Self.formattedPercentage(backedUp: backedUpCount, total: totalCount)
    }

    private var percentageColor: Color {
        guard known, totalCount > 0 else { return theme.textMuted }
        if isBackingUp { return theme.accentColor }
        if failedCount > 0 { return theme.err }
        if remainingCount > 0 { return theme.warn }
        return theme.ok
    }

    private var statusPillText: String {
        if !known {
            return isRecounting ? "CHECKING" : "NOT CHECKED"
        }
        if isBackingUp {
            return remainingCount > 0 ? "SYNCING · \(remainingCount) LEFT" : "SYNCING"
        }
        if failedCount > 0 {
            if pendingOnlyCount > 0 {
                return "\(failedCount) FAILED · \(pendingOnlyCount) PENDING"
            }
            return "\(failedCount) FAILED"
        }
        if remainingCount > 0 {
            return "\(remainingCount) PENDING"
        }
        return "ALL SYNCED"
    }

    private var statusPillForeground: Color {
        if !known { return theme.textMuted }
        if isBackingUp { return theme.accentColor }
        if failedCount > 0 { return theme.err }
        if remainingCount > 0 { return theme.warn }
        return theme.ok
    }

    private var statusPillBackground: Color {
        if !known { return theme.surfaceControl }
        if isBackingUp { return theme.accentSoftFill }
        if failedCount > 0 { return theme.errSoft }
        if remainingCount > 0 { return theme.warnSoft }
        return theme.okSoft
    }

    private var statusDotColor: Color? {
        if !known { return nil }
        if isBackingUp { return theme.accentColor }
        if failedCount > 0 { return theme.errDot }
        if remainingCount > 0 { return theme.warnDot }
        return nil
    }

    private var subtitleColor: Color {
        if !known { return theme.textSecondary }
        if failedCount > 0 && !isBackingUp { return theme.err }
        if remainingCount > 0 && !isBackingUp { return theme.warn }
        return theme.textSecondary
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Top label + honest status badge
            HStack(alignment: .center, spacing: 8) {
                Text("LIBRARY COVERAGE")
                    .font(.system(size: 10.5, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(theme.textMuted)

                Spacer(minLength: 4)

                HStack(spacing: 5) {
                    if let dotColor = statusDotColor {
                        Circle()
                            .fill(dotColor)
                            .frame(width: 6, height: 6)
                            .opacity(pulseActive ? 0.45 : 1.0)
                    } else if isFullySynced {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                    }
                    Text(statusPillText)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .foregroundStyle(statusPillForeground)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(statusPillBackground))
                .overlay(
                    Capsule()
                        .stroke(statusPillForeground.opacity(theme.isLight ? 0.22 : 0.30), lineWidth: 1)
                )
            }

            // Count + floored percentage
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if known {
                    Text(backedUpCount, format: .number)
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(theme.textPrimary)
                } else {
                    Text("—")
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textPrimary)
                }

                Text("/ \(totalCount.formatted())")
                    .font(.system(size: 13.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.textMuted)

                Spacer(minLength: 6)

                Text(percentageText)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(percentageColor)
            }

            // Precision segmented bar with guaranteed visible pending/failed tail
            SegmentedCoverageBar(
                backedUpCount: backedUpCount,
                totalCount: totalCount,
                pendingCount: pendingOnlyCount,
                failedCount: failedCount,
                known: known,
                isBackingUp: isBackingUp,
                pulseActive: pulseActive
            )

            // Actionable subtitle
            Text(subtitle)
                .font(.system(size: 12, weight: (remainingCount > 0 && known && !isBackingUp) ? .medium : .regular))
                .foregroundStyle(subtitleColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                pulseActive = true
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(known ? "\(backedUpCount) of \(totalCount) synced, \(statusPillText)" : "Coverage not checked yet")
    }
}

private struct SegmentedCoverageBar: View {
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
        case .backup: return "square.grid.2x2"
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
                            .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                        Text(tab.title)
                            .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                    }
                    .foregroundStyle(isSelected ? theme.textPrimary : theme.textMuted)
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
        .padding(.bottom, 8)
    }
}
