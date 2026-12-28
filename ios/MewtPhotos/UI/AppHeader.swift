// The header shown at the top of Backup, Library and Server.
// Pure SwiftUI; must never import Photos or PhotosUI (enforced by ci.yml).
import SwiftUI
import MewtPhotosCore

/// The folded-mountain mark, drawn to fill the frame it is given.
struct LogoMark: View {
    let ink: Color

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 28, y: size.height / 26)
            func facet(_ points: [CGPoint], _ color: Color) {
                var path = Path()
                path.addLines(points)
                path.closeSubpath()
                context.fill(path, with: .color(color))
            }
            facet([.init(x: 0, y: 5), .init(x: 0, y: 25), .init(x: 7, y: 20),
                   .init(x: 7, y: 11), .init(x: 14, y: 18), .init(x: 21, y: 11),
                   .init(x: 21, y: 20), .init(x: 28, y: 25), .init(x: 28, y: 5)], ink)
            facet([.init(x: 0, y: 5), .init(x: 6, y: 1), .init(x: 14, y: 8),
                   .init(x: 14, y: 18)], Color(hex: 0x558FE4))
            facet([.init(x: 14, y: 8), .init(x: 22, y: 1), .init(x: 28, y: 5),
                   .init(x: 14, y: 18)], Color(hex: 0x30D5A0))
        }
        .accessibilityHidden(true)
    }
}

struct AppHeader: View {
    let serverName: String
    let server: BackupPresentation.Server
    let appearance: MewtTheme
    let alertCount: Int
    let showsUnread: Bool
    let toggleAppearance: () -> Void
    let onOpenAlerts: () -> Void
    let onOpenServer: () -> Void
    @Environment(\.mewtTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 6))
        layout {
            HStack(spacing: 6) {
                LogoMark(ink: theme.textPrimary).frame(width: 28, height: 26)
                Text("Mewt Photos").font(.headline.bold()).tracking(-0.6).layoutPriority(1)
                    .foregroundStyle(theme.textPrimary)
            }
            .layoutPriority(1)
            HStack(spacing: 6) {
                Spacer(minLength: 0)
                Button(action: onOpenServer) {
                    HStack(spacing: 5) {
                        Circle().fill(server == .online ? theme.okDot : theme.warnDot).frame(width: 8, height: 8)
                        Text(server == .online ? serverName : server.label)
                            .font(.subheadline.weight(.medium)).lineLimit(1)
                    }
                    .foregroundStyle(server == .online ? theme.ok : theme.textSecondary)
                    .padding(.horizontal, 10).frame(minHeight: 38)
                    .background(server == .online ? theme.okSoft : theme.surface, in: Capsule())
                    .frame(minHeight: 44)
                }
                .accessibilityLabel("\(serverName), \(server.label). Open Server")
                Button(action: toggleAppearance) {
                    Image(systemName: appearance == .boreal ? "moon" : "sun.max")
                        .frame(width: 44, height: 44).background(theme.surface, in: Circle())
                }
                .accessibilityLabel(appearance == .boreal ? "Use Boreal Night" : "Use Boreal Day")
                Button(action: onOpenAlerts) {
                    Image(systemName: "bell").frame(width: 44, height: 44).background(theme.surface, in: Circle())
                        .overlay(alignment: .topTrailing) {
                            if showsUnread && alertCount > 0 {
                                Circle().fill(theme.errDot).frame(width: 8, height: 8).padding(5)
                            }
                        }
                }
                .accessibilityLabel("Alerts, \(alertCount)\(showsUnread ? ", new" : "")")
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.textPrimary)
    }
}
