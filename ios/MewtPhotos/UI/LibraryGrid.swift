// The Library photo grid and the details sheet it opens.
// Pure SwiftUI; must never import Photos or PhotosUI (enforced by ci.yml).
import SwiftUI

extension MewtMediaItem {
    var isVideo: Bool { sizeText.hasPrefix("Video") }
    var isLivePhoto: Bool { sizeText.hasPrefix("Live Photo") }
    var isHiddenInLibrary: Bool { sizeText.hasSuffix("Hidden") }
}

extension MewtItemStatus {
    /// A different shape for each state, so the badge never relies on colour. Nil when on the server.
    var badgeSymbol: String? {
        switch self {
        case .onServer: return nil
        case .pending: return "clock"
        case .failed: return "exclamationmark.triangle.fill"
        case .unavailable: return "icloud.slash"
        case .unconfirmed: return "circle.lefthalf.filled"
        case .unknown: return "questionmark"
        }
    }

    var badgeFill: Color {
        switch self {
        case .failed: return Color(hex: 0xB13148)
        case .pending: return Color(hex: 0x905108)
        case .onServer, .unavailable, .unconfirmed, .unknown: return Color(hex: 0x102237, alpha: 0.86)
        }
    }
}

struct LibraryGrid: View {
    let items: [MewtMediaItem]
    let onOpen: (String) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: typeSize.isAccessibilitySize ? 2 : 3)
        LazyVGrid(columns: columns, spacing: 5) {
            ForEach(items) { item in
                Button { onOpen(item.id) } label: { LibraryCell(item: item) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(spokenLabel(item))
                    .accessibilityHint("Shows file details")
            }
        }
    }

    private func spokenLabel(_ item: MewtMediaItem) -> String {
        [item.filename, item.sizeText, item.dateText, item.status.label]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}

private struct LibraryCell: View {
    let item: MewtMediaItem
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                AssetThumbnail(assetID: item.id) { placeholder }
            }
            .background(theme.accentSoftFill)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(alignment: .topTrailing) { statusBadge }
            .overlay(alignment: .bottomLeading) { kindMarker }
            .contentShape(Rectangle())
    }

    private var placeholder: some View {
        VStack(spacing: 4) {
            Image(systemName: item.isHiddenInLibrary ? "eye.slash" : (item.isVideo ? "film" : "photo"))
                .font(.title3)
                .foregroundStyle(theme.accentColor)
            Text(item.fileExtension)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .foregroundStyle(theme.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private var statusBadge: some View {
        if let symbol = item.status.badgeSymbol {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(item.status.badgeFill, in: Circle())
                .overlay(Circle().stroke(Color.white, lineWidth: 1))
                .padding(5)
        }
    }

    @ViewBuilder private var kindMarker: some View {
        if item.isVideo || item.isLivePhoto {
            Image(systemName: item.isVideo ? "play.fill" : "livephoto")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color(hex: 0x102237, alpha: 0.72), in: Circle())
                .padding(5)
        }
    }
}

struct LibraryItemSelection: Identifiable {
    let id: String
}

struct MediaDetailSheet<DataSource: MewtPhotosUIDataSource>: View {
    @ObservedObject var dataSource: DataSource
    let itemID: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        NavigationStack {
            ZStack {
                theme.sheetBackground.ignoresSafeArea()
                ScrollView {
                    if let item = dataSource.mediaItems.first(where: { $0.id == itemID }) {
                        content(item)
                    } else {
                        Text("This item is no longer in the library list.")
                            .font(.subheadline)
                            .foregroundStyle(theme.textSecondary)
                            .padding(32)
                    }
                }
            }
            .navigationTitle("Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .buttonStyle(.plain)
                        .foregroundStyle(theme.accentColor)
                }
            }
        }
    }

    private func content(_ item: MewtMediaItem) -> some View {
        VStack(spacing: 10) {
            AssetThumbnail(assetID: item.id) {
                Image(systemName: item.isVideo ? "film" : "photo")
                    .font(.largeTitle)
                    .foregroundStyle(theme.accentColor)
            }
            .frame(width: 112, height: 112)
            .background(theme.accentSoftFill)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityHidden(true)

            Text(item.filename)
                .font(.headline)
                .foregroundStyle(theme.textPrimary)
                .multilineTextAlignment(.center)
            Text(item.dateText.isEmpty ? item.sizeText : "\(item.sizeText) · \(item.dateText)")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)
            StatusCapsule(status: item.status)

            MediaDetails(
                item: item,
                canRetry: item.status == .failed && dataSource.presentation.actions.contains(.retryFailed),
                onRetry: { dataSource.retryItem(id: item.id) }
            )
        }
        .padding(16)
    }
}
