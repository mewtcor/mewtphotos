// 3-tab shell (Backup, Library, Server) with floating glass dock & Obsidian/Boreal themes.
// Pure SwiftUI/UIKit; must never import Photos or PhotosUI (enforced by ci.yml).
import SwiftUI
import UIKit
import MewtPhotosCore

// MARK: - Root Redesigned Shell

public struct MewtPhotosRedesignView<DataSource: MewtPhotosUIDataSource, ScannerContent: View, DiagnosticsContent: View>: View {
    @ObservedObject private var dataSource: DataSource
    @AppStorage("mewt.ui.theme") private var themeRaw: String = MewtTheme.boreal.rawValue
    @AppStorage("mewt.ui.accent") private var accentRaw: String = MewtAccent.cyan.rawValue
    @AppStorage("mewt.ui.haptics") private var hapticsEnabled = true
    @Environment(\.scenePhase) private var scenePhase

    @State private var selectedTab: MewtTab = .backup
    @State private var showingAlerts: Bool = false
    @State private var showingQRScanner: Bool = false
    @State private var showingDiagnostics: Bool = false
    @AppStorage("mewt.ui.seenAlerts") private var seenAlerts = SeenAlerts()
    @State private var expandedItemID: String?

    private let scannerBuilder: (@escaping (String) -> Void) -> ScannerContent
    private let diagnosticsBuilder: () -> DiagnosticsContent

    private var activeTheme: MewtTheme {
        MewtTheme(rawValue: themeRaw) ?? .boreal
    }

    private var accent: MewtAccent {
        MewtAccent(rawValue: accentRaw) ?? .cyan
    }

    private var palette: MewtThemePalette {
        activeTheme.palette(accent: accent)
    }

    public init(
        dataSource: DataSource,
        @ViewBuilder scanner: @escaping (@escaping (String) -> Void) -> ScannerContent,
        @ViewBuilder diagnostics: @escaping () -> DiagnosticsContent
    ) {
        self.dataSource = dataSource
        self.scannerBuilder = scanner
        self.diagnosticsBuilder = diagnostics
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            MewtBackground(
                appearance: activeTheme,
                glowOpacity: glowOpacity,
                isBusy: dataSource.isBackingUp
            )

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    header
                    tabContent
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 16)
            }
            .id(selectedTab)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                FloatingGlassDock(selectedTab: $selectedTab, accent: accent)
            }
        }
        .environment(\.mewtTheme, palette)
        .environment(\.thumbnailProvider, dataSource.thumbnails)
        .preferredColorScheme(activeTheme.colorScheme)
        .onChange(of: dataSource.alerts) { updateSeenAlerts() }
        .onChange(of: alertsSettled) { updateSeenAlerts() }
        .sensoryFeedback(trigger: dataSource.history.events) { old, new in
            guard hapticsEnabled else { return nil }
            switch BackupHistory.feedback(from: old, to: new) {
            case .started: return .start
            case .stopped: return .stop
            case .completed: return .success
            case nil: return nil
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                dataSource.onBecameActive()
            } else if phase == .background {
                // Only .background pauses an active backup; .inactive (Control Center) does not.
                dataSource.onEnteredBackground()
            }
        }
        .privacyCover(activeTheme)
        .sheet(isPresented: $showingAlerts) {
            AlertsSheetView(alerts: dataSource.alerts, accent: accent)
                .privacyCover(activeTheme)
                .environment(\.mewtTheme, palette)
                .preferredColorScheme(activeTheme.colorScheme)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingQRScanner) {
            NavigationStack {
                scannerBuilder { scannedPayload in
                    dataSource.pair(fromQRPayload: scannedPayload)
                    showingQRScanner = false
                }
                .navigationTitle("Pair Server")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showingQRScanner = false }
                            .buttonStyle(.plain)
                            .foregroundStyle(palette.accentColor)
                    }
                }
            }
            .privacyCover(activeTheme)
            .environment(\.mewtTheme, palette)
            .preferredColorScheme(activeTheme.colorScheme)
        }
        .sheet(isPresented: $showingDiagnostics) {
            NavigationStack {
                diagnosticsBuilder()
                    .navigationTitle("Stored Parts")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingDiagnostics = false }
                                .buttonStyle(.plain)
                                .foregroundStyle(palette.accentColor)
                        }
                    }
            }
            .privacyCover(activeTheme)
            .environment(\.mewtTheme, palette)
            .preferredColorScheme(activeTheme.colorScheme)
        }
    }

    /// Mock-up strengths: stronger while sending on Backup, faint behind Library and Server.
    private var glowOpacity: Double {
        guard selectedTab == .backup else { return 0.17 }
        let isDay = activeTheme == .boreal
        if dataSource.isBackingUp { return isDay ? 0.93 : 0.57 }
        return isDay ? 0.59 : 0.38
    }

    private var header: some View {
        AppHeader(
            serverName: dataSource.serverName,
            server: dataSource.presentation.server,
            appearance: activeTheme,
            alertCount: dataSource.alerts.count,
            showsUnread: seenAlerts.hasUnseen(in: alertKeys),
            toggleAppearance: {
                themeRaw = (activeTheme == .boreal ? MewtTheme.borealNight : .boreal).rawValue
            },
            onOpenAlerts: {
                seenAlerts.markSeen(alertKeys)
                showingAlerts = true
            },
            onOpenServer: { select(.server) }
        )
    }

    private var alertKeys: [String] { dataSource.alerts.map(\.seenKey) }

    /// True once the library has been compared, so an alert that is missing now has really cleared.
    private var alertsSettled: Bool {
        dataSource.presentation.matchedCount != nil && !dataSource.isRecounting && !dataSource.isBackingUp
    }

    private func updateSeenAlerts() {
        if showingAlerts { seenAlerts.markSeen(alertKeys) }
        if alertsSettled { seenAlerts.forgetCleared(current: alertKeys) }
    }

    private func select(_ tab: MewtTab) {
        withAnimation(ObsidianPalette.smoothCurve) {
            selectedTab = tab
        }
    }

    @ViewBuilder private var tabContent: some View {
        switch selectedTab {
        case .backup:
            BackupTab(
                dataSource: dataSource,
                accent: accent,
                appearance: activeTheme,
                expandedItemID: $expandedItemID,
                onOpenQR: { showingQRScanner = true },
                onSelectTab: { tab in select(tab) }
            )
        case .library:
            LibraryBentoTab(
                dataSource: dataSource,
                accent: accent,
                appearance: activeTheme,
                expandedItemID: $expandedItemID
            )
        case .server:
            ServerBentoTab(
                dataSource: dataSource,
                themeRaw: $themeRaw,
                accentRaw: $accentRaw,
                activeTheme: activeTheme,
                accent: accent,
                onOpenQR: { showingQRScanner = true },
                onOpenDiagnostics: { showingDiagnostics = true }
            )
        }
    }
}

// MARK: - Expandable Media Feed Row

struct ExpandableMediaRow: View {
    let item: MewtMediaItem
    let accent: MewtAccent
    let isExpanded: Bool
    var confirmedAt: Date? = nil
    let canRetry: Bool
    let onTap: () -> Void
    let onRetry: () -> Void
    @Environment(\.mewtTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onTap) {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                    : AnyLayout(HStackLayout(spacing: 10))
                layout {
                    AssetThumbnail(assetID: item.id) {
                        Image(systemName: item.sizeText.contains("Video") ? "film" : "photo")
                            .font(.title3).foregroundStyle(theme.accentColor)
                    }
                    .frame(width: 46, height: 46)
                    .background(theme.accentSoftFill)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.filename)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                            .truncationMode(.middle)
                        if let confirmedAt {
                            Text("Backed up \(confirmedAt.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption).foregroundStyle(theme.textSecondary)
                        } else {
                            Text(item.dateText.isEmpty ? item.sizeText : "\(item.sizeText) · \(item.dateText)")
                                .font(.caption).foregroundStyle(theme.textSecondary)
                        }
                    }

                    if !typeSize.isAccessibilitySize { Spacer(minLength: 2) }

                    StatusCapsule(status: item.status)

                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(theme.textMuted)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(minHeight: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint("Shows or hides original file details")

            if isExpanded {
                MediaDetails(item: item, canRetry: canRetry, onRetry: onRetry)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

struct StatusCapsule: View {
    let status: MewtItemStatus
    @Environment(\.mewtTheme) private var theme

    private var foreground: Color {
        switch status {
        case .onServer: return theme.ok
        case .failed: return theme.err
        case .pending: return theme.warn
        case .unknown, .unavailable, .unconfirmed: return theme.textSecondary
        }
    }

    private var fill: Color {
        switch status {
        case .onServer: return theme.okSoft
        case .failed: return theme.errSoft
        case .pending: return theme.warnSoft
        case .unknown, .unavailable, .unconfirmed: return theme.surfaceControl
        }
    }

    var body: some View {
        Text(status.label)
            .font(.caption.weight(.medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(fill))
    }
}

/// Original files, destination and Retry. Shown by the expanded list row and by the grid's details sheet.
struct MediaDetails: View {
    let item: MewtMediaItem
    let canRetry: Bool
    let onRetry: () -> Void
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Original files")
                    .font(.caption)
                    .foregroundStyle(theme.textMuted)
                Spacer()
                Text("\(item.resourceParts.count) part\(item.resourceParts.count == 1 ? "" : "s")")
                    .font(.caption2.monospaced())
                    .foregroundStyle(theme.textSecondary)
            }

            ForEach(item.resourceParts, id: \.self) { part in
                Text(part)
                    .font(.caption.monospaced())
                    .foregroundStyle(theme.textPrimary)
            }

            Divider().overlay(theme.border)

            AdaptiveRow(alignment: .top) {
                Text(item.destinationSummary)
                    .font(.caption2.monospaced())
                    .foregroundStyle(theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text(item.shaSummary)
                    .font(.caption2.monospaced())
                    .foregroundStyle(theme.accentColor)
            }

            if canRetry {
                Button(action: onRetry) {
                    Label("Retry this item", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.ctaForeground)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(theme.ctaFill))
                }
                .buttonStyle(ScalePressButtonStyle())
                .padding(.top, 4)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(theme.surfaceInner)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(theme.border, lineWidth: 1)
        )
    }
}

// MARK: - Tab 2: Library & Coverage

private struct LibraryBentoTab<DataSource: MewtPhotosUIDataSource>: View {
    @ObservedObject var dataSource: DataSource
    let accent: MewtAccent
    let appearance: MewtTheme
    @Binding var expandedItemID: String?
    @Environment(\.mewtTheme) private var theme

    @AppStorage("mewt.ui.libraryLayout") private var layout: LibraryLayout = .grid
    @State private var searchText: String = ""
    @State private var filter: LibraryFilter = .all
    @State private var selection: LibraryItemSelection?

    enum LibraryLayout: String, CaseIterable {
        case grid = "Grid"
        case list = "List"
    }

    enum LibraryFilter: String, CaseIterable {
        case pending = "Needs attention"
        case onServer = "On server"
        case all = "All"
    }

    private var filteredItems: [MewtMediaItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if filter == .all && query.isEmpty { return dataSource.mediaItems }
        return dataSource.mediaItems.filter { item in
            let matchesFilter: Bool = {
                switch filter {
                case .pending: return [MewtItemStatus.pending, .failed, .unavailable, .unconfirmed].contains(item.status)
                case .onServer: return item.status == .onServer
                case .all: return true
                }
            }()
            let matchesQuery = query.isEmpty || item.filename.localizedCaseInsensitiveContains(query)
            return matchesFilter && matchesQuery
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            AdaptiveRow {
                VStack(alignment: .leading, spacing: 2) {
                    Text(dataSource.photoAccessState.canRun ? "Full library access granted" : "Photo access required")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(dataSource.photoAccessState.canRun ? theme.ok : theme.warn)
                    Text("Library")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(theme.textPrimary)
                }
                Spacer()
                Button { dataSource.recountLibrary() } label: {
                    Label(dataSource.isRecounting ? "Checking" : "Recount", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(theme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(minHeight: 38)
                        .background(Capsule().fill(theme.surface))
                        .overlay(Capsule().stroke(theme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(dataSource.isRecounting || dataSource.isBackingUp)
            }

            if !dataSource.photoAccessState.canRun {
                PhotoAccessBanner(
                    state: dataSource.photoAccessState,
                    message: dataSource.photoAccessMessage,
                    accent: accent,
                    onAllowAccess: { dataSource.requestPhotoAccess() }
                )
            }

            // Search Bar (pinned at top so it never overlaps filenames)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.footnote)
                    .foregroundStyle(theme.textMuted)
                TextField("File name, e.g. IMG_4303", text: $searchText)
                    .font(.footnote.monospaced())
                    .foregroundStyle(theme.textPrimary)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(theme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(theme.isLight ? theme.cardFill : theme.surfaceControl)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(theme.border, lineWidth: 1)
            )

            // Filter Pills
            PillSwitch(options: LibraryFilter.allCases, selection: $filter)

            PillSwitch(options: LibraryLayout.allCases, selection: $layout)

            results
        }
        .sheet(item: $selection) { selected in
            MediaDetailSheet(dataSource: dataSource, itemID: selected.id)
                .privacyCover(appearance)
                .environment(\.mewtTheme, theme)
                .environment(\.thumbnailProvider, dataSource.thumbnails)
                .preferredColorScheme(appearance.colorScheme)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder private var results: some View {
        let items = filteredItems
        if items.isEmpty {
            GlassCard(padding: 0) {
                Text(searchText.isEmpty ? "No items in this filter." : "No item named \"\(searchText)\" is in this list.")
                    .font(.footnote)
                    .foregroundStyle(theme.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(24)
            }
        } else if layout == .grid {
            LibraryGrid(items: items) { id in
                dataSource.inspectItemIfNeeded(id: id)
                selection = LibraryItemSelection(id: id)
            }
        } else {
            list(items)
        }
    }

    private func list(_ items: [MewtMediaItem]) -> some View {
        // Lazy list for 4,500+ library items
        GlassCard(padding: 0) {
            LazyVStack(spacing: 0) {
                ForEach(items) { item in
                    ExpandableMediaRow(
                        item: item,
                        accent: accent,
                        isExpanded: expandedItemID == item.id,
                        canRetry: item.status == .failed && dataSource.presentation.actions.contains(.retryFailed),
                        onTap: {
                            let opening = expandedItemID != item.id
                            if opening { dataSource.inspectItemIfNeeded(id: item.id) }
                            withAnimation(ObsidianPalette.smoothCurve) {
                                expandedItemID = opening ? item.id : nil
                            }
                        },
                        onRetry: { dataSource.retryItem(id: item.id) }
                    )
                    Divider().overlay(theme.border)
                }
            }
        }
    }
}

/// The rounded segmented control used for the Library filter and the Grid/List switch.
private struct PillSwitch<Option: Hashable & RawRepresentable>: View where Option.RawValue == String {
    let options: [Option]
    @Binding var selection: Option
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        AdaptiveRow(spacing: 4) {
            ForEach(options, id: \.self) { option in
                pill(option)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(theme.isLight ? theme.surfaceInner : theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(theme.border, lineWidth: 1)
        )
    }

    private func pill(_ option: Option) -> some View {
        let isSelected = selection == option
        return Button {
            withAnimation(ObsidianPalette.smoothCurve) { selection = option }
        } label: {
            Text(option.rawValue)
                .font(.caption.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? theme.textPrimary : theme.textMuted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(isSelected ? theme.surfaceSelected : .clear)
                )
                .shadow(
                    color: (isSelected && theme.isLight) ? theme.cardShadow : .clear,
                    radius: 4,
                    x: 0,
                    y: 1
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Tab 3: Server, 24/7 Mac mini & Diagnostics

private struct ServerBentoTab<DataSource: MewtPhotosUIDataSource>: View {
    @ObservedObject var dataSource: DataSource
    @Binding var themeRaw: String
    @Binding var accentRaw: String
    let activeTheme: MewtTheme
    let accent: MewtAccent
    let onOpenQR: () -> Void
    let onOpenDiagnostics: () -> Void
    @Environment(\.mewtTheme) private var theme
    @Environment(\.accessibilityShowButtonShapes) private var showButtonShapes

    @AppStorage("mewt.ui.haptics") private var hapticsEnabled = true
    @State private var editingAddress: Bool = false
    @State private var confirmingForget: Bool = false
    @State private var draftAddress: String = ""
    @State private var manualAddress: String = ""
    @State private var manualCode: String = ""

    private var storageCard: some View {
        let status = dataSource.presentation
        return GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Storage").font(.headline).accessibilityAddTraits(.isHeader)
                if status.server == .online {
                    LabeledContent("Archive size", value: dataSource.serverArchiveSizeText)
                    LabeledContent("Free space", value: dataSource.serverFreeSpaceText)
                    LabeledContent("Files stored", value: status.storedFiles?.formatted() ?? "—")
                } else {
                    Text("Storage details appear when the server is connected.")
                        .foregroundStyle(theme.textSecondary)
                }
            }
            .font(.subheadline).monospacedDigit()
            .foregroundStyle(theme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Destination & Tools")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(theme.textSecondary)
                Text("Server")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(theme.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            connectionCard

            if dataSource.isPaired {
                storageCard
                addressCard
            }

            autoBackupCard

            themeCard

            toolsCard

            AdaptiveRow {
                Text(dataSource.appVersionText)
                Spacer()
                Text("Plain HTTP · Local LAN")
            }
            .font(.caption2.monospaced())
            .foregroundStyle(theme.textMuted)
            .padding(.horizontal, 4)
        }
    }

    private var connectionCard: some View {
        GlassCard {
            VStack(spacing: 14) {
                AdaptiveRow(spacing: 12) {
                    Image(systemName: "server.rack")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                        .frame(width: 40, height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(theme.accentSoftFill)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(dataSource.isPaired ? dataSource.serverName : "No server paired")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.textPrimary)
                        Text(dataSource.isPaired ? dataSource.serverAddress : dataSource.connectionSummary)
                            .font(.caption.monospaced())
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(2)
                    }

                    Spacer()

                    Text(dataSource.presentation.server.label)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(dataSource.presentation.server == .online ? theme.ok : theme.warn)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(dataSource.presentation.server == .online ? theme.okSoft : theme.warnSoft))
                }

                if dataSource.isPaired {
                    Button("Check connection") { dataSource.checkConnection() }
                        .buttonStyle(.plain)
                        .foregroundStyle(theme.accentColor)
                        .underline(showButtonShapes)
                        .disabled(dataSource.isPairingBusy || dataSource.isBackingUp)

                    Text(dataSource.connectionSummary)
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    pairingControls
                }

                if let notice = dataSource.pairingNoticeText {
                    AlertBannerCard(title: "Saved", detail: notice, isError: false)
                }

                if let error = dataSource.pairingErrorText {
                    VStack(spacing: 8) {
                        AlertBannerCard(title: "Connection issue", detail: error, isError: true)
                        Button {
                            openAppSettings()
                        } label: {
                            Text("Open Settings")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(theme.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(RoundedRectangle(cornerRadius: 12).fill(theme.surfaceInner))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder private var pairingControls: some View {
        if dataSource.isQRScannerAvailable {
            QuickActionPill(
                title: "Scan Server QR Code",
                systemImage: "qrcode.viewfinder",
                accent: accent,
                isPrimary: true,
                isDisabled: dataSource.isPairingBusy
            ) {
                onOpenQR()
            }
        }

        Divider().overlay(theme.border)

        VStack(alignment: .leading, spacing: 8) {
            Text("OR PAIR MANUALLY")
                .font(.caption2.weight(.semibold))
                .tracking(0.8)
                .foregroundStyle(theme.textMuted)

            TextField("http://192.168.4.20:8788", text: $manualAddress)
                .font(.footnote.monospaced())
                .foregroundStyle(theme.textPrimary)
                .keyboardType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 10).fill(theme.surfaceInner))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.border, lineWidth: 1))

            TextField("Pairing code shown on dashboard", text: $manualCode)
                .font(.footnote.monospaced())
                .foregroundStyle(theme.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.characters)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 10).fill(theme.surfaceInner))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.border, lineWidth: 1))

            Button {
                dataSource.pairManually(address: manualAddress, code: manualCode)
                manualCode = ""
            } label: {
                Text(dataSource.isPairingBusy ? "Pairing…" : "Pair")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 12).fill(theme.surfaceHover))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.borderStrong, lineWidth: 1))
            }
            .buttonStyle(ScalePressButtonStyle())
            .disabled(dataSource.isPairingBusy || manualAddress.isEmpty || manualCode.isEmpty)

            Text("If iOS asks for Local Network access, tap Allow, then press Pair again.")
                .font(.caption2)
                .foregroundStyle(theme.textMuted)
        }
    }

    private var addressCard: some View {
        GlassCard {
            if editingAddress {
                VStack(spacing: 8) {
                    TextField("http://192.168.4.20:8788", text: $draftAddress)
                        .font(.footnote.monospaced())
                        .foregroundStyle(theme.textPrimary)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 10).fill(theme.surfaceInner))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.accentColor, lineWidth: 1))

                    AdaptiveRow(spacing: 8) {
                        Button("Cancel") { editingAddress = false }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(theme.textSecondary)
                            .background(RoundedRectangle(cornerRadius: 10).fill(theme.surfaceInner))
                            .buttonStyle(.plain)

                        Button("Save") {
                            dataSource.saveServerAddress(draftAddress)
                            editingAddress = false
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.ctaForeground)
                        .background(RoundedRectangle(cornerRadius: 10).fill(theme.ctaFill))
                        .buttonStyle(.plain)
                        .disabled(dataSource.isPairingBusy || draftAddress.isEmpty)
                    }
                }
            } else {
                AdaptiveRow(spacing: 8) {
                    Button {
                        draftAddress = dataSource.serverAddress
                        editingAddress = true
                    } label: {
                        Text("Edit address")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(theme.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 12).fill(theme.surfaceInner))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        confirmingForget = true
                    } label: {
                        Text("Forget server")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(theme.err)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 12).fill(theme.errSoft))
                    }
                    .buttonStyle(.plain)
                    .disabled(dataSource.isPairingBusy || dataSource.isBackingUp)
                    .alert("Forget this server?", isPresented: $confirmingForget) {
                        Button("Forget server", role: .destructive) { dataSource.forgetServer() }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("This iPhone will stop backing up until you pair it again. Photos already on the server stay there.")
                    }
                }
            }
        }
    }

    // 24/7 Auto-Backup (BGProcessingTask while charging on home Wi-Fi)
    private var autoBackupCard: some View {
        GlassCard {
            let canSchedule = dataSource.isPaired && dataSource.photoAccessState.canRun
            let isOn = canSchedule && dataSource.autoBackup247Enabled
            Toggle(isOn: $dataSource.autoBackup247Enabled) {
                VStack(alignment: .leading, spacing: 3) {
                    AdaptiveRow(spacing: 6) {
                        Text("Automatic backup")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.textPrimary)
                        Text(isOn ? "On" : "Off")
                            .font(.caption2.monospaced().weight(.semibold))
                            .foregroundStyle(isOn ? theme.ok : theme.accentColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(isOn ? theme.okSoft : theme.accentSoftFill)
                            )
                    }
                    Text(dataSource.autoBackupStatusText)
                        .font(.caption)
                        .foregroundStyle(theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(theme.isLight ? theme.ctaFill : theme.accentColor)
            .disabled(!canSchedule)
            .opacity(canSchedule ? 1.0 : 0.6)
        }
    }

    // Appearance: Theme (Obsidian / Boreal) + Obsidian Accent Picker
    private var themeCard: some View {
        GlassCard {
            VStack(spacing: 12) {
                HStack {
                    Text("Theme").foregroundStyle(theme.textPrimary)
                    Spacer()
                    // A plain Menu, because a menu-style Picker gets a grey shape from Button Shapes.
                    Menu {
                        Picker("Theme", selection: $themeRaw) {
                            ForEach(MewtTheme.allCases) { option in
                                Label(option.displayName, systemImage: option == .boreal ? "sun.max" : "moon")
                                    .tag(option.rawValue)
                            }
                        }
                        .pickerStyle(.inline)
                    } label: {
                        HStack(spacing: 5) {
                            Text(activeTheme.displayName).underline(showButtonShapes)
                            Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(theme.accentColor)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .accessibilityLabel("Theme")
                    .accessibilityValue(activeTheme.displayName)
                }

                Toggle("Vibration feedback", isOn: $hapticsEnabled)
                    .foregroundStyle(theme.textPrimary)
                    .tint(theme.isLight ? theme.ctaFill : theme.accentColor)

                if activeTheme == .obsidian {
                    Divider().overlay(theme.border)

                    AdaptiveRow {
                        Text("Accent")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(theme.textSecondary)
                        Spacer()
                        AdaptiveRow(spacing: 6) {
                            ForEach(MewtAccent.allCases) { option in
                                Button {
                                    withAnimation(ObsidianPalette.smoothCurve) {
                                        accentRaw = option.rawValue
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Circle().fill(option.color).frame(width: 8, height: 8)
                                        Text(option.displayName)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 34)
                                    .foregroundStyle(accentRaw == option.rawValue ? theme.textPrimary : theme.textMuted)
                                    .background(
                                        Capsule()
                                            .fill(accentRaw == option.rawValue ? theme.surfaceSelected : .clear)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    // Tools & Diagnostics
    private var toolsCard: some View {
        GlassCard(padding: 0) {
            VStack(spacing: 0) {
                Button(action: onOpenDiagnostics) {
                    HStack {
                        Label("Stored parts of a photo or video", systemImage: "square.stack.3d.up")
                            .font(.footnote)
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.textMuted)
                    }
                    .padding(14)
                    .frame(minHeight: 50)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(theme.border)

                if let url = dataSource.logExportURL {
                    ShareLink(item: url) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Label("Export diagnostics log", systemImage: "square.and.arrow.up")
                                    .font(.footnote)
                                    .foregroundStyle(theme.textPrimary)
                                Text("Files › On My iPhone › MewtPhotos")
                                    .font(.caption2)
                                    .foregroundStyle(theme.textMuted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(theme.textMuted)
                        }
                        .padding(14)
                        .frame(minHeight: 50)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                } else {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Export diagnostics log")
                                .font(.footnote)
                                .foregroundStyle(theme.textMuted)
                            Text("Log file appears after first run")
                                .font(.caption2)
                                .foregroundStyle(theme.textMuted)
                        }
                        Spacer()
                    }
                    .padding(14)
                }
            }
        }
    }
}

// MARK: - Shared Banners & Alerts Sheet

private struct PhotoAccessBanner: View {
    let state: MewtPhotoAccessState
    let message: String
    let accent: MewtAccent
    let onAllowAccess: () -> Void
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "lock.fill")
                    .font(.subheadline)
                    .foregroundStyle(theme.warn)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(state == .notDetermined ? "Photo access needed" : "Full photo access required")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.warn)
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if state == .notDetermined {
                Button(action: onAllowAccess) {
                    Text("Allow Access")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.ctaForeground)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.ctaFill))
                }
                .buttonStyle(ScalePressButtonStyle())
            } else if state != .restricted {
                Button {
                    openAppSettings()
                } label: {
                    Text("Open Settings")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.surfaceHover))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.borderStrong, lineWidth: 1))
                }
                .buttonStyle(ScalePressButtonStyle())
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(theme.warnSoft))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.warn.opacity(0.28), lineWidth: 1))
    }
}

struct AlertBannerCard: View {
    let title: String
    let detail: String
    let isError: Bool
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.subheadline)
                .foregroundStyle(isError ? theme.err : theme.ok)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isError ? theme.err : theme.ok)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isError ? theme.errSoft : theme.okSoft)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke((isError ? theme.err : theme.ok).opacity(0.28), lineWidth: 1)
        )
    }
}

func openAppSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
    }
}

private struct AlertsSheetView: View {
    let alerts: [MewtAlertItem]
    let accent: MewtAccent
    @Environment(\.dismiss) private var dismiss
    @Environment(\.mewtTheme) private var theme

    var body: some View {
        NavigationStack {
            ZStack {
                theme.sheetBackground.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 12) {
                        if alerts.isEmpty {
                            Text("No active alerts.")
                                .font(.footnote)
                                .foregroundStyle(theme.textMuted)
                                .padding(.top, 32)
                        } else {
                            ForEach(alerts) { alert in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(alert.title)
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(alert.isError ? theme.err : theme.textPrimary)
                                    Text(alert.detail)
                                        .font(.caption)
                                        .foregroundStyle(theme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(alert.isError ? theme.errSoft : theme.cardFill)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(alert.isError ? theme.err.opacity(0.25) : theme.border, lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Alerts & Safety")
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
}

// MARK: - Xcode Preview

#Preview("Boreal · Backup") {
    MewtPhotosRedesignView(dataSource: PreviewMewtDataSource(), scanner: { _ in EmptyView() }, diagnostics: { EmptyView() })
}

#Preview("Checking library · Large text") {
    MewtPhotosRedesignView(dataSource: PreviewMewtDataSource(checking: true), scanner: { _ in EmptyView() }, diagnostics: { EmptyView() })
        .dynamicTypeSize(.accessibility2)
}

#Preview("Transfer") {
    MewtPhotosRedesignView(dataSource: PreviewMewtDataSource(transferring: true), scanner: { _ in EmptyView() }, diagnostics: { EmptyView() })
}

#Preview("Server offline") {
    MewtPhotosRedesignView(dataSource: PreviewMewtDataSource(server: .offline), scanner: { _ in EmptyView() }, diagnostics: { EmptyView() })
}

#Preview("Boreal Night · Retry") {
    let defaults = UserDefaults(suiteName: "BorealNightPreview")!
    let _ = defaults.set(MewtTheme.borealNight.rawValue, forKey: "mewt.ui.theme")
    MewtPhotosRedesignView(dataSource: PreviewMewtDataSource(failed: true), scanner: { _ in EmptyView() }, diagnostics: { EmptyView() })
        .defaultAppStorage(defaults)
}

#Preview("Obsidian") {
    let defaults = UserDefaults(suiteName: "ObsidianPreview")!
    let _ = defaults.set(MewtTheme.obsidian.rawValue, forKey: "mewt.ui.theme")
    MewtPhotosRedesignView(dataSource: PreviewMewtDataSource(), scanner: { _ in EmptyView() }, diagnostics: { EmptyView() })
        .defaultAppStorage(defaults)
}
