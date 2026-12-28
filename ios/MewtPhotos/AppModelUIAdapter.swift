// Bridges @Observable AppModel + BackupModel to MewtPhotosUIDataSource (ObservableObject)
// using Observation tracking so SwiftUI stays reactive without polling or importing Photos (see ci.yml).
import Combine
import Foundation
import Observation
import SwiftUI
import MewtPhotosCore

@MainActor
final class AppModelUIAdapter: MewtPhotosUIDataSource {
    let objectWillChange = ObservableObjectPublisher()
    private let model: AppModel
    private let provider = ThumbnailProvider()
    private var thumbnailScope: UUID?
    private var thumbnailAccess: LibraryAccess?

    var thumbnails: ThumbnailProvider? { photoAccessState.canRun ? provider : nil }
    var history: BackupHistory { isPaired ? model.history : BackupHistory() }
    var historyUnavailable: Bool { model.historyUnavailable }
    private var visibleRun: RunRecord? {
        guard let run = model.backup?.record, run.destination == nil || run.destination == model.destination else { return nil }
        return run
    }
    var runFinishedAt: Date? { visibleRun?.finishedAt }
    private var cachedMediaItems: [MewtMediaItem] = []
    private(set) var recentItems: [MewtMediaItem] = []
    private var cachedAlerts: [MewtAlertItem] = []
    private var cachedRunTotals: RunTotals?
    private var formattedDateCache: [String: String] = [:]
    private var lastListRebuildAt: ContinuousClock.Instant?
    private var deferredRebuildTask: Task<Void, Never>?

    init(model: AppModel) {
        self.model = model
        refreshRunTotals()
        rebuildDerivedState()
        observeStructuralChanges()
        observeTelemetryChanges()
    }

    // MARK: - Pairing & Server

    var serverName: String {
        model.serverStatus?.serverName ?? model.pairedInfo?.serverName ?? "Unpaired"
    }

    var serverAddress: String {
        model.pairedInfo?.serverURL ?? ""
    }

    var isPaired: Bool {
        switch model.serverReachability {
        case .unpaired, .repair: return false
        case .unknown, .offline, .online: return true
        }
    }

    var isPairingBusy: Bool {
        model.isBusy || isBackingUp
    }

    var isQRScannerAvailable: Bool {
        PairScanner.isAvailable
    }

    var connectionSummary: String {
        model.statusText
    }

    var pairingErrorText: String? {
        model.errorText
    }

    var pairingNoticeText: String? {
        model.noticeText
    }

    // MARK: - Library & Coverage

    var photoAccessState: MewtPhotoAccessState {
        model.backup?.photoAccess ?? .notDetermined
    }

    var photoAccessMessage: String {
        model.backup?.photoAccess.message ?? LibraryAccess.notDetermined.message
    }

    var presentation: BackupPresentation {
        let backup = model.backup
        let comparison = BackupPresentation.Comparison(
            snapshot: backup?.coverage,
            scopeMatches: backup?.coverageScope == model.pairingScope,
            checking: backup?.recounting == true,
            failed: backup?.coverageFailed == true,
            parts: backup?.coverageParts ?? .identifiersOnly
        )
        let run: BackupPresentation.Run?
        if let record = visibleRun, let totals = cachedRunTotals {
            run = BackupPresentation.Run(status: record.status, totals: totals,
                                         stopReason: backup?.stopMessage,
                                         belongsToServer: record.destination != nil)
        } else {
            run = nil
        }
        return BackupPresentation(server: model.serverReachability, access: photoAccessState,
                                  comparison: comparison, transferring: isBackingUp,
                                  verifyingArchive: model.verifying || model.serverStatus?.verifyRunning == true,
                                  lastRun: run, storedFiles: model.serverStatus?.storedFiles)
    }

    var isRecounting: Bool {
        model.backup?.recounting ?? false
    }

    var hiddenCount: Int {
        model.backup?.libraryCounts?.hidden ?? 0
    }

    // MARK: - Server Archive Metrics

    var serverArchiveSizeText: String {
        guard let bytes = model.serverStatus?.storedBytes else { return "—" }
        return ItemParts.formatBytes(bytes)
    }

    var serverFreeSpaceText: String {
        guard let free = model.serverStatus?.freeBytes else { return "—" }
        return ItemParts.formatBytes(free)
    }

    // MARK: - Live Transfer Telemetry

    var isBackingUp: Bool {
        model.backup?.running ?? false
    }

    var activeFileName: String {
        guard photoAccessState.canRun else { return "" }
        return model.backup?.activeFileName ?? ""
    }

    var activeItemProgressText: String? {
        guard let backup = model.backup, backup.running else { return nil }
        if !backup.activeFileName.isEmpty, let totals = cachedRunTotals, totals.considered > 0 {
            return totals.progressText(phase: backup.activePhaseText)
        }
        return backup.activePhaseText
    }

    var runProgressPercent: Int? {
        guard let backup = model.backup, backup.running, !backup.activeFileName.isEmpty else { return nil }
        return cachedRunTotals?.progressPercent
    }

    var activeFileProgress: Double {
        model.backup?.activeFileProgress ?? 0
    }

    var transferSpeedMBps: Double {
        model.backup?.transferSpeedMBps ?? 0
    }

    var speedSamples: [Double] {
        model.backup?.speedSamples ?? [0, 0, 0, 0, 0, 0, 0, 0]
    }

    // MARK: - Run Summary & Safety

    var stopWarning: String? {
        model.backup?.stopMessage
    }

    var editsNoticeText: String {
        BackupPlanner.editsNotice
    }

    var autoBackup247Enabled: Bool {
        get { model.autoBackup247Enabled }
        set { model.setAutoBackup247(newValue) }
    }

    var autoBackupStatusText: String {
        if !isPaired {
            return "Pair with your server to enable overnight Wi-Fi sync."
        }
        if !photoAccessState.canRun {
            return "Full photo access is required for automatic overnight sync."
        }
        if !model.autoBackup247Enabled {
            return "Off · Turn on to sync automatically over home Wi-Fi while charging."
        }
        if let last = history.lastAutomatic {
            return "On · Last automatic attempt: \(last.date.formatted(date: .abbreviated, time: .shortened)) · \(last.outcome.title)"
        }
        return "On · iOS chooses when to run while charging on home Wi-Fi."
    }

    var mediaItems: [MewtMediaItem] {
        cachedMediaItems
    }

    var alerts: [MewtAlertItem] {
        cachedAlerts
    }

    var logExportURL: URL? {
        model.logURL
    }

    var appVersionText: String {
        "Version \(model.versionText) (build \(model.buildText)) · Git \(model.gitSHAText)"
    }

    // MARK: - Actions

    func startBackup() {
        guard let backup = model.backup else { return }
        Task { await backup.start(pairing: model) }
    }

    func stopBackup() {
        model.backup?.stop()
    }

    func retryFailed() {
        guard let backup = model.backup else { return }
        Task { await backup.retryFailed(pairing: model) }
    }

    func retryItem(id: String) {
        guard let backup = model.backup else { return }
        Task { await backup.retry(assetId: id, pairing: model) }
    }

    func recountLibrary() {
        guard let backup = model.backup else { return }
        Task { await backup.recount(pairing: model) }
    }

    func requestPhotoAccess() {
        guard let backup = model.backup else { return }
        Task {
            await backup.requestPhotoAccess()
            await backup.recount(pairing: model)
        }
    }

    func triggerServerVerify() {
        Task { await model.triggerServerVerify() }
    }

    func checkConnection() {
        Task {
            await model.refreshServerStatus()
            if model.serverReachability == .online, model.backup?.running == false {
                await model.backup?.recount(pairing: model)
            }
        }
    }

    func inspectItemIfNeeded(id: String) {
        model.backup?.inspectResourceParts(assetId: id)
    }

    func saveServerAddress(_ address: String) {
        Task {
            await model.changeAddress(address)
            if case .paired = model.state {
                await model.refreshServerStatus()
                await model.backup?.recount(pairing: model)
            }
        }
    }

    func forgetServer() {
        Task { await model.forget() }
    }

    func pair(fromQRPayload payload: String) {
        Task { await model.pair(fromQRPayload: payload) }
    }

    func pairManually(address: String, code: String) {
        Task { await model.pairManually(address: address, code: code) }
    }

    func onBecameActive() {
        provider.invalidate()
        model.backup?.refreshPhotoAccess()
        if model.backup?.running == false && model.backup?.recounting == false {
            model.backup?.invalidateServerEvidence()
        }
        Task {
            await model.retryPendingFinish()
            if case .paired = model.state {
                await model.refreshServerStatus()
                if model.backup?.running != true && model.serverReachability == .online {
                    await model.backup?.recount(pairing: model)
                }
            }
        }
    }

    func onEnteredBackground() {
        if !(model.backup?.isBackgroundRun ?? false) {
            model.backup?.stop()
        }
        if model.autoBackup247Enabled && isPaired && photoAccessState.canRun {
            BackgroundSyncScheduler.shared.scheduleNext(reason: "entered_background")
        }
    }

    // MARK: - Observation Bridge & Derived Models

    /// Watches structural state that affects the library list or alerts, rebuilding derived arrays
    /// only when those actually change (never on high-frequency upload progress ticks).
    private func observeStructuralChanges() {
        if thumbnailScope != model.pairingScope || thumbnailAccess != photoAccessState {
            thumbnailScope = model.pairingScope
            thumbnailAccess = photoAccessState
            provider.invalidate()
        }
        withObservationTracking {
            _ = model.state
            _ = model.pairingScope
            _ = model.connectionCheck
            _ = model.isBusy
            _ = model.errorText
            _ = model.noticeText
            _ = model.connectionText
            _ = model.serverStatus
            _ = model.verifying
            _ = model.autoBackup247Enabled
            if let backup = model.backup {
                _ = backup.photoAccess
                _ = backup.libraryCounts
                _ = backup.librarySnapshot
                _ = backup.unresolvedParts
                _ = backup.pcCount
                _ = backup.pcCountFailed
                _ = backup.coverage
                _ = backup.coverageScope
                _ = backup.coverageParts
                _ = backup.coverageFailed
                _ = backup.record
                _ = backup.stopMessage
                _ = backup.running
                _ = backup.recounting
                _ = backup.inspectedParts
            }
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.refreshRunTotals()
                self.scheduleDerivedStateRebuild()
                self.objectWillChange.send()
                self.observeStructuralChanges()
            }
        }
    }

    /// Rebuilds the 4,500+ item list immediately when idle, or throttled to ~1 Hz while a backup is
    /// actively finishing multiple photos per second so the Main Thread stays smooth and cool.
    private func scheduleDerivedStateRebuild() {
        let isRunning = model.backup?.running ?? false
        guard isRunning, photoAccessState.canRun else {
            deferredRebuildTask?.cancel()
            deferredRebuildTask = nil
            rebuildDerivedState()
            lastListRebuildAt = .now
            return
        }
        let now = ContinuousClock.now
        if let last = lastListRebuildAt {
            let parts = last.duration(to: now).components
            let elapsed = Double(parts.seconds) + Double(parts.attoseconds) / 1e18
            if elapsed < 1.0 {
                if deferredRebuildTask == nil {
                    deferredRebuildTask = Task { @MainActor [weak self] in
                        try? await Task.sleep(for: .milliseconds(1000))
                        guard let self, !Task.isCancelled else { return }
                        self.deferredRebuildTask = nil
                        self.rebuildDerivedState()
                        self.lastListRebuildAt = .now
                        self.objectWillChange.send()
                    }
                }
                return
            }
        }
        deferredRebuildTask?.cancel()
        deferredRebuildTask = nil
        rebuildDerivedState()
        lastListRebuildAt = now
    }

    /// Watches high-frequency live transfer telemetry without rebuilding or sorting the 4,500+ item list.
    private func observeTelemetryChanges() {
        withObservationTracking {
            _ = model.history
            _ = model.historyUnavailable
            if let backup = model.backup {
                _ = backup.activeFileName
                _ = backup.activePhaseText
                _ = backup.activeFileProgress
                _ = backup.transferSpeedMBps
                _ = backup.speedSamples
            }
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.objectWillChange.send()
                self.observeTelemetryChanges()
            }
        }
    }

    private func cachedDateText(assetId: String, date: Date?) -> String {
        guard let date else { return "" }
        if let cached = formattedDateCache[assetId] { return cached }
        let formatted = date.formatted(date: .abbreviated, time: .shortened)
        formattedDateCache[assetId] = formatted
        return formatted
    }

    private func rebuildDerivedState() {
        cachedMediaItems = buildMediaItems()
        recentItems = history.recent.compactMap { transfer in
            guard model.backup?.librarySnapshot.contains(where: { $0.assetId == transfer.assetID && !$0.hidden }) == true
            else { return nil }
            return cachedMediaItems.first { $0.id == transfer.assetID }
        }
        cachedAlerts = buildAlerts()
    }

    private func refreshRunTotals() {
        cachedRunTotals = visibleRun?.totals
    }

    private func buildMediaItems() -> [MewtMediaItem] {
        guard let backup = model.backup, backup.photoAccess.canRun else {
            formattedDateCache.removeAll()
            return []
        }
        let hasCoverage = presentation.matchedCount != nil
        let missingIds = Set(hasCoverage ? backup.coverage?.missing.map(\.assetId) ?? [] : [])
        let runInScope = visibleRun?.destination != nil
        var outcomeByAsset: [String: ItemOutcome] = [:]
        if let entries = visibleRun?.entries {
            for entry in entries {
                outcomeByAsset[entry.assetId] = entry.outcome
            }
        }

        if backup.libraryCounts != nil {
            let mapped = backup.librarySnapshot.map { item -> MewtMediaItem in
                let outcome = outcomeByAsset[item.assetId]
                var (status, destination, sha) = Self.describe(
                    outcome: outcome,
                    hasCoverage: hasCoverage,
                    isMissing: missingIds.contains(item.assetId),
                    runInScope: runInScope
                )
                // Only qualify a positive result. A failed, skipped or pending item keeps its own reason.
                if backup.unresolvedParts.contains(item.assetId), status == .onServer {
                    (status, destination, sha) = (.unconfirmed, "On the server, but not every part could be confirmed",
                                                  "Parts unconfirmed")
                }
                let ext = ((item.fileName as NSString).pathExtension.uppercased())
                let kindLabel: String = {
                    switch item.kind {
                    case .photo: return item.hidden ? "Photo · Hidden" : "Photo"
                    case .video: return item.hidden ? "Video · Hidden" : "Video"
                    case .livePhoto: return item.hidden ? "Live Photo · Hidden" : "Live Photo"
                    }
                }()
                let dateText = cachedDateText(assetId: item.assetId, date: item.date)
                let parts = backup.inspectedParts[item.assetId] ?? ["\(item.fileName) (\(kindLabel))"]
                return MewtMediaItem(
                    id: item.assetId,
                    filename: item.fileName,
                    fileExtension: ext.isEmpty ? "FILE" : ext,
                    sizeText: kindLabel,
                    dateText: dateText,
                    status: status,
                    resourceParts: parts,
                    destinationSummary: destination,
                    shaSummary: sha
                )
            }
            // Show failed / pending / unavailable items ahead of those on the server, newest first within each status.
            return mapped.sorted { lhs, rhs in
                Self.sortRank(lhs.status) < Self.sortRank(rhs.status)
            }
        }

        // Fallback before first recount: show entries from the saved RunRecord if one exists.
        guard runInScope, let entries = visibleRun?.entries else { return [] }
        return entries.map { entry in
            let (status, destination, sha) = Self.describe(outcome: entry.outcome, hasCoverage: false,
                                                          isMissing: false, runInScope: runInScope)
            let ext = (entry.fileName as NSString).pathExtension.uppercased()
            let dateText = cachedDateText(assetId: entry.assetId, date: entry.date)
            let parts = backup.inspectedParts[entry.assetId] ?? [entry.fileName]
            return MewtMediaItem(
                id: entry.assetId,
                filename: entry.fileName,
                fileExtension: ext.isEmpty ? "FILE" : ext,
                sizeText: "Run entry",
                dateText: dateText,
                status: status,
                resourceParts: parts,
                destinationSummary: destination,
                shaSummary: sha
            )
        }
    }

    private func buildAlerts() -> [MewtAlertItem] {
        var list: [MewtAlertItem] = []
        let run = (visibleRun?.finishedAt ?? visibleRun?.startedAt).map { String($0.timeIntervalSince1970) } ?? ""

        if let stopMessage = model.backup?.stopMessage {
            // An attempt that never reached the server saves no run, so its history event tells two of them apart.
            let attempt = history.events.first { [.started, .stopped, .failed, .attention, .finished, .complete].contains($0.outcome) }
            list.append(MewtAlertItem(id: "stop", title: "Backup stopped", detail: stopMessage, isError: true,
                                      occurrence: attempt?.id.uuidString ?? run))
        }

        if let record = visibleRun, let totals = cachedRunTotals {
            if totals.failed > 0 {
                let sample = record.entries.lazy.compactMap { entry -> String? in
                    if case .failed = entry.outcome { return entry.fileName }
                    return nil
                }.prefix(4).joined(separator: ", ")
                let advice = presentation.actions.contains(.retryFailed)
                    ? "Use Retry failed on the Backup screen."
                    : "Check the selected server, then use Back up now to check the originals again."
                let canShowNames = photoAccessState.canRun && !sample.isEmpty
                list.append(MewtAlertItem(
                    id: "failed",
                    title: "\(totals.failed) item\(totals.failed == 1 ? "" : "s") failed in last run",
                    detail: canShowNames ? "\(sample). \(advice)" : advice,
                    isError: true,
                    occurrence: run
                ))
            }
            if totals.unavailable > 0 {
                list.append(MewtAlertItem(
                    id: "unavailable",
                    title: "\(totals.unavailable) item\(totals.unavailable == 1 ? "" : "s") unavailable",
                    detail: "iCloud-only or unsupported originals are skipped and never counted as backed up.",
                    isError: false,
                    occurrence: run
                ))
            }
            if record.destination != nil, model.backup?.pcCountFailed == false,
               let pcCount = model.backup?.pcCount, pcCount < totals.verified + totals.alreadyOnPC {
                list.append(MewtAlertItem(
                    id: "mismatch",
                    title: "Server count is lower than last run",
                    detail: "The server holds \(pcCount) items from this iPhone, fewer than the \(totals.verified + totals.alreadyOnPC) counted. Check the backup folder and run again.",
                    isError: true
                ))
            }
        }

        if model.backup?.coverageFailed == true {
            list.append(MewtAlertItem(
                id: "coverage_failed",
                title: "Coverage check failed",
                detail: "Make sure the server is on and reachable on Wi-Fi, then tap Recount.",
                isError: true
            ))
        }

        if model.backup?.pcCountFailed == true {
            list.append(MewtAlertItem(
                id: "count_failed",
                title: "Could not read server count",
                detail: "Make sure the server is reachable, then tap Recount.",
                isError: true
            ))
        }

        if let error = model.errorText {
            list.append(MewtAlertItem(id: "pair_error", title: "Server connection", detail: error, isError: true, occurrence: error))
        }

        if let backup = model.backup, !backup.photoAccess.canRun {
            list.append(MewtAlertItem(id: "photo_access", title: "Photo library access", detail: backup.photoAccess.message, isError: false))
        }

        return list
    }

    private static func sortRank(_ status: MewtItemStatus) -> Int {
        switch status {
        case .failed: return 0
        case .pending: return 1
        case .unavailable: return 2
        case .unconfirmed: return 3
        case .unknown: return 4
        case .onServer: return 5
        }
    }

    private static func describe(
        outcome: ItemOutcome?,
        hasCoverage: Bool,
        isMissing: Bool,
        runInScope: Bool
    ) -> (MewtItemStatus, String, String) {
        if runInScope, case .failed(let reason)? = outcome {
            return (.failed, "Last run: " + reason, "Failed in last run")
        }
        if runInScope, case .unavailable(let reason)? = outcome {
            return (.unavailable, "Last run: " + reason, "Skipped in last run")
        }
        if runInScope, outcome == .pending {
            return (.pending, "Waiting to transfer", "Pending")
        }
        if hasCoverage && !isMissing {
            if runInScope, outcome == .verified {
                return (.onServer, "Sent and verified in the last run", "Still on server")
            }
            return (.onServer, "Found on the server by its library ID", "Already on server")
        }
        if hasCoverage && isMissing {
            return (.pending, "Not currently found on server", "Pending")
        }
        if let outcome {
            switch outcome {
            case .failed, .unavailable: break
            case .verified:
                return (.unknown, "Verified in last run", "Current coverage unchecked")
            case .alreadyOnPC:
                return (.unknown, "Already on server in last run", "Current coverage unchecked")
            case .pending:
                return (.unknown, "Pending in last run", "Current coverage unchecked")
            }
        }
        return (.unknown, "Recount or pair to check server status", "Unchecked")
    }
}
