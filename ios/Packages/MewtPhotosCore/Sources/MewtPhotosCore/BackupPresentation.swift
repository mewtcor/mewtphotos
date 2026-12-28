/// One snapshot for the Backup screen. No live transfer is inferred from a saved record.
public struct BackupPresentation: Sendable {
    public enum Server: Equatable, Sendable {
        case unpaired, repair(RepairReason), unknown, offline, online
    }

    public enum Parts: Equatable, Sendable {
        /// A primary identifier match alone cannot prove that all required originals are present.
        case identifiersOnly, missingCompanion, confirmed

        public static func supports(kind: ItemKind, companions: Int, hasPairedVideo: Bool, canNameCompanion: Bool) -> Bool {
            if companions == 0 { return kind != .livePhoto }
            guard companions == 1, canNameCompanion else { return false }
            // With Live turned off, Photos reports a plain photo but keeps its paired video. Both parts are sent and checked.
            return kind == .livePhoto ? hasPairedVideo : kind == .photo
        }

        /// A server that checked every pair proves the parts of each held item. Otherwise only a completed run can.
        public static func afterComparison(hasUnresolved: Bool, pairsChecked: Bool, completedRun: Self?) -> Self {
            if hasUnresolved { return .missingCompanion }
            return pairsChecked ? .confirmed : completedRun ?? .identifiersOnly
        }

        /// A resumed plan appends new items, while PhotoKit lists newest first. Match by identity.
        public static func afterBackup(_ record: RunRecord, resumed: Bool, plannedPairs: Set<String>,
                                       library: [LibraryItem], currentPairs: Set<String>) -> Self {
            guard !resumed, record.status == .finished, record.entries.count == library.count,
                  plannedPairs == currentPairs else { return .identifiersOnly }
            var confirmed = Set<String>()
            for entry in record.entries {
                guard entry.outcome == .verified || entry.outcome == .alreadyOnPC else { return .identifiersOnly }
                confirmed.insert(entry.assetId)
            }
            for item in library {
                guard confirmed.remove(item.assetId) != nil else { return .identifiersOnly }
                if item.kind == .livePhoto && !currentPairs.contains(item.assetId) { return .missingCompanion }
            }
            return .confirmed
        }
    }

    public enum Comparison: Sendable {
        case unknown, checking, failed
        case current(Coverage, parts: Parts)

        /// A refresh can leave the old snapshot in memory. Only use it in its original server and access scope.
        public init(snapshot: Coverage?, scopeMatches: Bool, checking: Bool, failed: Bool,
                    parts: Parts = .identifiersOnly) {
            if checking { self = .checking }
            else if failed { self = .failed }
            else if scopeMatches, let snapshot { self = .current(snapshot, parts: parts) }
            else { self = .unknown }
        }
    }

    public struct Run: Equatable, Sendable {
        public let status: RunStatus
        public let totals: RunTotals
        public let stopReason: String?
        public let belongsToServer: Bool

        /// Legacy records have no server identity. Keep their totals for history only.
        public init(status: RunStatus, totals: RunTotals, stopReason: String? = nil, belongsToServer: Bool = false) {
            self.status = status
            self.totals = totals
            self.stopReason = stopReason
            self.belongsToServer = belongsToServer
        }
    }

    public enum State: Equatable, Sendable {
        case unpaired, repair, access(LibraryAccess), connectionUnknown, offline
        case checking, unknown, checkFailed, empty, pending, stopped, transferring, attention, matched, complete
    }

    public enum Action: Hashable, Sendable {
        case pair, openServer, requestAccess, explainAccess, recount, backUp, stop, retryFailed, verifyArchive
    }

    public let server: Server
    public let access: LibraryAccess
    public let verifyingArchive: Bool
    public let lastRun: Run?
    public let storedFiles: Int?
    public let libraryTotal: Int?
    public let matchedCount: Int?
    public let serverOnlyCount: Int?
    public let state: State
    public let actions: Set<Action>

    /// Archive verification is a separate server task, never the main backup control.
    public var primaryAction: Action? {
        [.stop, .pair, .openServer, .requestAccess, .explainAccess, .retryFailed, .backUp, .recount]
            .first { actions.contains($0) }
    }

    public init(server: Server, access: LibraryAccess, comparison: Comparison = .unknown,
                transferring: Bool = false, verifyingArchive: Bool = false,
                lastRun: Run? = nil, storedFiles: Int? = nil) {
        self.server = server
        self.access = access
        self.verifyingArchive = verifyingArchive
        self.lastRun = lastRun
        self.storedFiles = server == .online ? storedFiles : nil
        if server == .online, access.canRun, case .current(let coverage, _) = comparison {
            matchedCount = coverage.held
            libraryTotal = coverage.held + coverage.missing.count
            serverOnlyCount = coverage.onPCOnly
        } else {
            matchedCount = nil
            libraryTotal = nil
            serverOnlyCount = nil
        }

        let run = lastRun?.belongsToServer == true ? lastRun : nil
        state = Self.status(server: server, access: access, comparison: comparison,
                            transferring: transferring, run: run)

        var allowed: Set<Action> = []
        if server == .online && !verifyingArchive && !transferring { allowed.insert(.verifyArchive) }
        switch state {
        case .transferring: allowed.insert(.stop)
        case .unpaired, .repair: allowed.insert(.pair)
        case .access: allowed.insert(access == .notDetermined ? .requestAccess : .explainAccess)
        case .offline, .connectionUnknown: allowed.insert(.openServer)
        case .checking: break
        case .unknown, .empty: allowed.insert(.recount)
        case .checkFailed, .attention, .pending, .stopped, .matched, .complete:
            allowed.insert(.recount)
            if state != .checkFailed || run?.status == .stopped || run?.status == .running {
                allowed.insert(.backUp)
            }
            if (state == .attention || state == .checkFailed), let run, run.totals.failed > 0 {
                allowed.insert(.retryFailed)
            }
        }
        actions = allowed
    }

    private static func status(server: Server, access: LibraryAccess, comparison: Comparison,
                               transferring: Bool, run: Run?) -> State {
        if transferring { return .transferring }
        switch server {
        case .unpaired: return .unpaired
        case .repair: return .repair
        case .online, .offline, .unknown: break
        }
        guard access.canRun else { return .access(access) }
        guard server == .online else { return server == .offline ? .offline : .connectionUnknown }

        switch comparison {
        case .checking: return .checking
        case .failed: return .checkFailed
        case .current(let coverage, let parts) where coverage.missing.isEmpty:
            if coverage.held == 0 { return .empty }
            // Fresh part-level evidence supersedes older failures, which remain in Last run.
            if parts == .confirmed { return .complete }
        default: break
        }
        if let run {
            if run.totals.failed > 0 || run.totals.unavailable > 0 { return .attention }
            if run.status == .stopped { return .stopped }
            if run.status == .running || run.totals.pending > 0 { return .pending }
        }
        guard case .current(let coverage, let parts) = comparison else { return .unknown }
        return coverage.missing.isEmpty && parts == .identifiersOnly ? .matched : .pending
    }
}
