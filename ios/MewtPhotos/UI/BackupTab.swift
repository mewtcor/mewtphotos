import SwiftUI
import MewtPhotosCore

extension BackupHistory.Outcome {
    var title: String {
        switch self {
        case .started: "Backup started"
        case .complete: "Backup confirmed"
        case .finished: "Run finished · coverage unconfirmed"
        case .attention: "Backup needs attention"
        case .stopped: "Backup stopped"
        case .failed: "Couldn’t start backup"
        case .checked: "Library checked"
        case .checkFailed: "Library check failed"
        case .skippedAccess: "Skipped · photo access needed"
        case .skippedOffline: "Skipped · server offline"
        case .skippedBusy: "Skipped · backup in progress"
        }
    }
}

extension BackupPresentation.Server {
    var label: String {
        switch self {
        case .online: "Connected"
        case .offline: "Offline"
        case .unknown: "Not checked"
        case .unpaired: "Unpaired"
        case .repair: "Pair again"
        }
    }
}

struct BackupTab<DataSource: MewtPhotosUIDataSource>: View {
    @ObservedObject var dataSource: DataSource
    let accent: MewtAccent
    let appearance: MewtTheme
    @Binding var expandedItemID: String?
    let onOpenQR: () -> Void
    let onSelectTab: (MewtTab) -> Void
    @Environment(\.mewtTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityShowButtonShapes) private var showButtonShapes
    @State private var showingDetails = false
    @State private var showingOriginals = false

    private var status: BackupPresentation { dataSource.presentation }

    private var historyLabel: String {
        if let date = dataSource.history.lastSuccess {
            return "Last backup \(date.formatted(.relative(presentation: .named)))"
        }
        return "Backup history and details"
    }

    private var headline: (title: String, symbol: String, tint: Color) {
        let blue = Color(hex: 0x9ED4FF)
        let amber = Color(hex: 0xFFD079)
        switch status.state {
        case .unpaired: return ("Pair a server", "qrcode", blue)
        case .repair: return ("Pair again", "link.badge.plus", amber)
        case .access(let access):
            return (access == .limited ? "Limited photo access" : "Photo access needed", "lock", amber)
        case .offline: return ("Server offline", "wifi.slash", Color(hex: 0xCEDBE9))
        case .connectionUnknown: return ("Check connection", "wifi", blue)
        case .checking: return ("Checking library", "magnifyingglass", blue)
        case .unknown: return ("Coverage unknown", "questionmark", blue)
        case .checkFailed: return ("Couldn’t check library", "exclamationmark", amber)
        case .empty: return ("No photos or videos found", "photo", blue)
        case .pending: return ("Backup pending", "clock", amber)
        case .stopped: return ("Backup stopped", "stop.fill", amber)
        case .transferring: return ("Backing up photos", "arrow.up", blue)
        case .attention: return ("Backup needs attention", "exclamationmark", Color(hex: 0xFFA999))
        case .matched: return ("Library items on server", "link", blue)
        case .complete: return ("All backed up", "checkmark", Color(hex: 0x87EFC9))
        }
    }

    private var subtitle: String {
        let server = dataSource.serverName
        switch status.state {
        case .unpaired: return "Scan a QR code or enter your server details."
        case .repair: return "Check your pairing in Server."
        case .access: return dataSource.photoAccessMessage
        case .offline, .connectionUnknown: return "Check \(server) and your Wi-Fi connection."
        case .checking: return "Comparing this iPhone with \(server)"
        case .unknown, .checkFailed: return "Recount to check which originals are on \(server)."
        case .empty: return "Refresh after adding photos or videos."
        case .transferring: return dataSource.activeFileName.isEmpty ? "Preparing originals…" : dataSource.activeFileName
        case .attention:
            if let totals = status.lastRun?.totals {
                return "\(totals.failed) failed · \(totals.unavailable) unavailable"
            }
        case .stopped: return "Back up to continue the stopped run."
        case .complete:
            if let total = status.libraryTotal { return "\(total.formatted()) library items on \(server)" }
        case .matched, .pending: break
        }
        if let matched = status.matchedCount, let total = status.libraryTotal {
            return "\(matched.formatted()) of \(total.formatted()) items on \(server)"
        }
        return "Continue backing up to \(server)"
    }

    var body: some View {
        VStack(spacing: 12) {
            if let warning = dataSource.stopWarning {
                AlertBannerCard(title: "Backup notice", detail: warning, isError: true)
            }
            if status.state == .transferring && !status.access.canRun {
                Text(dataSource.photoAccessMessage).foregroundStyle(theme.warn)
            }
            VStack(spacing: 5) {
                BorealFolder(symbol: headline.symbol, tint: headline.tint, recent: dataSource.history.recent)
                    .saturation(status.server == .offline ? 0.3 : 1)
                    .padding(.bottom, 9)
                Text(headline.title)
                    .font(.largeTitle.bold()).tracking(-0.8)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.body).monospacedDigit()
                    .foregroundStyle(theme.textSecondary)
                Button { showingDetails = true } label: {
                    Label(historyLabel,
                          systemImage: "clock.arrow.circlepath")
                        .font(.subheadline.weight(.medium)).underline(showButtonShapes)
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.accentColor)
                controls
                if status.verifyingArchive {
                    Label("Verifying archive", systemImage: "checkmark.shield").font(.subheadline)
                }
                Button { showingOriginals = true } label: {
                    HStack(spacing: 5) {
                        Text("Originals only")
                        Image(systemName: "info.circle")
                    }
                    .font(.subheadline).underline(showButtonShapes)
                    .foregroundStyle(theme.textSecondary).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .multilineTextAlignment(.center)
            storage
            files
        }
        .foregroundStyle(theme.textPrimary)
        .sheet(isPresented: $showingDetails) {
            details
                .privacyCover(appearance)
                .environment(\.mewtTheme, theme)
                .preferredColorScheme(appearance.colorScheme)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("Originals only", isPresented: $showingOriginals) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("\(dataSource.editsNoticeText) Nothing is deleted from your iPhone. Hidden items may be excluded. Originals stored only in iCloud may be unavailable.")
        }
    }

    private var controls: some View {
        // At the largest text sizes the bar needs its own line beside a readable Stop button.
        let stacked = status.state == .transferring && typeSize.isAccessibilitySize
        let row = stacked ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        return VStack(spacing: 8) {
            row {
                if status.state == .transferring {
                    if let percent = dataSource.runProgressPercent {
                        HStack(spacing: 10) {
                            ProgressView(value: Double(percent), total: 100).tint(theme.ctaFill)
                            Text("\(percent)%").font(.headline.monospacedDigit()).fixedSize()
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Backup progress")
                        .accessibilityValue("\(percent) percent")
                    } else {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 52).accessibilityLabel("Preparing originals")
                    }
                    Button(action: dataSource.stopBackup) {
                        HStack(spacing: 7) {
                            Image(systemName: "stop.fill").foregroundStyle(theme.err)
                            Text("Stop").foregroundStyle(theme.textPrimary)
                        }
                        .font(.headline).fixedSize()
                        .padding(.horizontal, 16).frame(minHeight: 52)
                        .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.borderStrong))
                    }
                    .buttonStyle(ScalePressButtonStyle())
                    .accessibilityLabel("Stop backup")
                } else if let action = status.primaryAction {
                    Button { perform(action) } label: {
                        actionLabel(action)
                            .font(.headline).foregroundStyle(theme.ctaForeground)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(theme.ctaFill.gradient, in: RoundedRectangle(cornerRadius: 16))
                            .shadow(color: theme.ctaShadow, radius: 7, y: 4)
                    }
                    .buttonStyle(ScalePressButtonStyle())
                } else {
                    ProgressView().frame(maxWidth: .infinity, minHeight: 52)
                        .accessibilityLabel("Checking library")
                }
                Menu {
                    ForEach([BackupPresentation.Action.backUp, .recount, .retryFailed, .verifyArchive], id: \.self) { action in
                        if status.actions.contains(action) && action != status.primaryAction {
                            Button { perform(action) } label: { actionLabel(action) }
                        }
                    }
                    Button { onSelectTab(.library) } label: { Label("Library", systemImage: "photo.stack") }
                    Button { onSelectTab(.server) } label: { Label("Server", systemImage: "server.rack") }
                    if dataSource.isQRScannerAvailable && !dataSource.isBackingUp {
                        Button(action: onOpenQR) { Label("Pair by QR code", systemImage: "qrcode.viewfinder") }
                            .disabled(dataSource.isPairingBusy)
                    }
                } label: {
                    Image(systemName: "ellipsis").font(.title3.bold()).foregroundStyle(theme.textPrimary)
                        .frame(width: 52, height: 52).background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .accessibilityLabel("Backup options")
            }
            if status.state == .transferring {
                if let progress = dataSource.activeItemProgressText { Text(progress).font(.headline).monospacedDigit() }
                if !dataSource.activeFileName.isEmpty {
                    Text("This file \(Int(dataSource.activeFileProgress * 100))% · \(String(format: "%.1f MB/s", dataSource.transferSpeedMBps))")
                        .monospacedDigit()
                }
                if dataSource.speedSamples.contains(where: { $0 > 0 }) {
                    TransferSparkline(samples: dataSource.speedSamples, accent: accent).accessibilityHidden(true)
                }
                Text("Keep this screen open while backing up.").foregroundStyle(theme.textSecondary)
            }
        }
        .font(.subheadline)
    }

    private func actionLabel(_ action: BackupPresentation.Action) -> Label<Text, Image> {
        switch action {
        case .backUp: Label("Back up now", systemImage: "arrow.up.circle")
        case .recount: Label("Recount library", systemImage: "arrow.clockwise")
        case .retryFailed: Label("Retry failed", systemImage: "arrow.clockwise.circle")
        case .verifyArchive: Label("Verify archive", systemImage: "checkmark.shield")
        case .requestAccess: Label("Allow photo access", systemImage: "photo")
        case .explainAccess: Label("Open Settings", systemImage: "gear")
        case .pair: Label("Pair a server", systemImage: "link")
        case .openServer: Label("Open Server", systemImage: "server.rack")
        case .stop: Label("Stop", systemImage: "stop.fill")
        }
    }

    private func perform(_ action: BackupPresentation.Action) {
        guard status.actions.contains(action) else { return }
        switch action {
        case .backUp: dataSource.startBackup()
        case .recount: dataSource.recountLibrary()
        case .retryFailed: dataSource.retryFailed()
        case .verifyArchive: dataSource.triggerServerVerify()
        case .requestAccess: dataSource.requestPhotoAccess()
        case .explainAccess: openAppSettings()
        case .pair, .openServer: onSelectTab(.server)
        case .stop: dataSource.stopBackup()
        }
    }

    private var storage: some View {
        Button { onSelectTab(.server) } label: {
            HStack(spacing: 10) {
                Image(systemName: "server.rack").foregroundStyle(theme.accentColor)
                if status.server == .online {
                    Text("\(dataSource.serverArchiveSizeText) archived").fontWeight(.semibold)
                    Spacer(minLength: 0)
                    Text("\(dataSource.serverFreeSpaceText) free").foregroundStyle(theme.textSecondary)
                } else {
                    Text("Server storage")
                    Spacer(minLength: 0)
                    Text(status.server.label).foregroundStyle(theme.textSecondary)
                }
                Image(systemName: "chevron.right").font(.caption.weight(.bold))
            }
            .font(.subheadline).monospacedDigit()
            .padding(15).background(theme.cardFill, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.border))
        }
        .buttonStyle(.plain)
    }

    private var files: some View {
        let first = dataSource.mediaItems.first?.status
        let attention = first == .failed || first == .unavailable || first == .unconfirmed || first == .pending
        let recent = !attention && !dataSource.recentItems.isEmpty
        let items = (recent ? dataSource.recentItems : dataSource.mediaItems).prefix(3)
        return VStack(spacing: 0) {
            HStack {
                Text(recent ? "Recent backups" : "Library items").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { onSelectTab(.library) } label: {
                    Text("View all").font(.subheadline.weight(.medium)).underline(showButtonShapes)
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.accentColor)
            }
            ForEach(items) { item in
                ExpandableMediaRow(item: item, accent: accent, isExpanded: expandedItemID == item.id,
                                   confirmedAt: recent ? dataSource.history.recent.first { $0.assetID == item.id }?.date : nil,
                                   canRetry: item.status == .failed && status.actions.contains(.retryFailed),
                                   onTap: {
                    let opening = expandedItemID != item.id
                    if opening { dataSource.inspectItemIfNeeded(id: item.id) }
                    expandedItemID = opening ? item.id : nil
                }, onRetry: { dataSource.retryItem(id: item.id) })
                if item.id != items.last?.id { Divider() }
            }
            if items.isEmpty {
                Text("No library items to show").font(.subheadline).foregroundStyle(theme.textSecondary)
                    .padding(.vertical)
            }
        }
    }

    private var timeline: some View {
        Section("History · \(dataSource.serverName)") {
            if dataSource.historyUnavailable {
                Label("History could not be read or saved on this iPhone.", systemImage: "exclamationmark.triangle")
            }
            if dataSource.history.events.isEmpty {
                Text("No history recorded for this pairing yet.").foregroundStyle(.secondary)
            }
            ForEach(dataSource.history.events) { event in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: event.automatic ? "moon" : "clock")
                        .foregroundStyle(theme.accentColor).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.automatic ? "Automatic · \(event.outcome.title)" : event.outcome.title)
                            .font(.subheadline.weight(.semibold))
                        Text(event.date.formatted(date: .abbreviated, time: .standard))
                            .font(.caption).foregroundStyle(.secondary)
                        if let totals = event.totals {
                            Text("\(totals.alreadyOnPC) already on server · \(totals.verified) verified · \(totals.failed) failed · \(totals.unavailable) unavailable · \(totals.pending) pending")
                                .font(.footnote).monospacedDigit()
                        } else if let matched = event.matched, let count = event.libraryCount {
                            Text("\(matched) of \(count) items on server").font(.footnote)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var details: some View {
        NavigationStack {
            List {
                timeline
                if let total = status.libraryTotal, let matched = status.matchedCount {
                    Section("Current library") {
                        LabeledContent("On server", value: "\(matched.formatted()) of \(total.formatted())")
                        if total > 0 {
                            SegmentedCoverageBar(backedUpCount: matched, totalCount: total,
                                                 pendingCount: total - matched, failedCount: 0,
                                                 known: true, isBackingUp: false, pulseActive: false)
                                .accessibilityHidden(true)
                            LabeledContent("Not on server", value: (total - matched).formatted())
                        }
                        if status.state != .complete {
                            Text("Finding an item on the server doesn’t confirm every part of a Live Photo or RAW pair.")
                                .font(.footnote)
                        }
                        LabeledContent("Visible hidden items", value: dataSource.hiddenCount.formatted())
                    }
                }
                if let run = status.lastRun {
                    let totals = run.totals
                    Section(run.status == .running && dataSource.isBackingUp ? "Current run" : "Last run") {
                        if !run.belongsToServer { Text("The server for this saved run is unknown.").font(.footnote) }
                        if let finished = dataSource.runFinishedAt {
                            LabeledContent("Recorded finish", value: finished.formatted(date: .abbreviated, time: .standard))
                        }
                        LabeledContent("Items considered", value: totals.considered.formatted())
                        LabeledContent("Already on server", value: totals.alreadyOnPC.formatted())
                        LabeledContent("Verified", value: totals.verified.formatted())
                        LabeledContent("Failed", value: totals.failed.formatted())
                        LabeledContent("Unavailable", value: totals.unavailable.formatted())
                        if totals.pending > 0 { LabeledContent("Pending", value: totals.pending.formatted()) }
                        if let reason = run.stopReason { Text(reason) }
                        if totals.unavailable > 0 {
                            Text("Unavailable originals are skipped by Retry failed. Check that the originals are downloaded to your iPhone.")
                                .font(.footnote)
                        }
                    }
                }
                Section("Server") {
                    LabeledContent(dataSource.serverName, value: status.server.label)
                    if let files = status.storedFiles { LabeledContent("Files stored", value: files.formatted()) }
                    if let extra = status.serverOnlyCount { LabeledContent("Server-only items kept", value: extra.formatted()) }
                }
            }
            .navigationTitle("Backup history")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { showingDetails = false }.buttonStyle(.plain).foregroundStyle(theme.accentColor) }
        }
    }
}
