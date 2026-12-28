import Foundation

/// Display metadata only. The resumable run and its upload decisions live in RunStore.
public struct BackupHistory: Codable, Equatable, Sendable {
    public enum Outcome: String, Codable, Sendable {
        case started, complete, finished, attention, stopped, failed
        case checked, checkFailed, skippedAccess, skippedOffline, skippedBusy
    }

    public struct Event: Identifiable, Codable, Equatable, Sendable {
        public let id: UUID
        public let date: Date
        public let outcome: Outcome
        public let automatic: Bool
        public let totals: RunTotals?
        public let matched: Int?
        public let libraryCount: Int?

        public init(_ outcome: Outcome, at date: Date = Date(), id: UUID = UUID(), automatic: Bool = false,
                    totals: RunTotals? = nil, coverage: Coverage? = nil) {
            self.id = id
            self.date = date
            self.outcome = outcome
            self.automatic = automatic
            self.totals = totals
            matched = coverage?.held
            libraryCount = coverage.map { $0.held + $0.missing.count }
        }

        public static func ended(id: UUID, run: RunRecord, automatic: Bool, confirmed: Bool,
                                 at end: Date = Date()) -> Self {
            let totals = run.totals
            let outcome: Outcome
            if run.status != .finished || totals.pending > 0 {
                outcome = .stopped
            } else if totals.failed > 0 || totals.unavailable > 0 {
                outcome = .attention
            } else if confirmed && totals.considered > 0 && run.finishedAt != nil {
                outcome = .complete
            } else {
                outcome = .finished
            }
            return Self(outcome, at: run.finishedAt ?? end, id: id, automatic: automatic, totals: totals)
        }
    }

    public private(set) var events: [Event] = []
    public private(set) var lastSuccess: Date?
    public private(set) var lastAutomatic: Event?
    public struct Confirmation: Codable, Equatable, Sendable {
        public let assetID: String
        public let date: Date
    }
    public private(set) var recent: [Confirmation] = []
    public var recentIDs: [String] { recent.map(\.assetID) }

    public init() {}

    public mutating func record(_ event: Event) {
        events.removeAll { $0.id == event.id }
        // Refreshes on foregrounding shouldn't crowd backups out of the timeline.
        if event.outcome == .checked || event.outcome == .checkFailed {
            events.removeAll { $0.outcome == .checked || $0.outcome == .checkFailed }
        }
        events.insert(event, at: 0)
        if events.count > 20 { events.removeLast() }
        if event.outcome == .complete { lastSuccess = event.date }
        if event.automatic { lastAutomatic = event }
    }

    public enum Feedback: Equatable, Sendable {
        case started, stopped, completed
    }

    /// The feedback owed for a change in `events`. Loading saved history, switching server and automatic runs give none.
    public static func feedback(from old: [Event], to new: [Event], now: Date = Date()) -> Feedback? {
        guard let event = new.first, event != old.first, !event.automatic else { return nil }
        let before = old.first { $0.id == event.id }?.outcome
        switch event.outcome {
        case .started:
            // A start saved by an earlier launch also arrives as new, but its date is old.
            return before == nil && abs(now.timeIntervalSince(event.date)) < 5 ? .started : nil
        case .stopped:
            return before == .started ? .stopped : nil
        case .complete:
            return before == .started ? .completed : nil
        default:
            return nil
        }
    }

    /// Called only after all parts of a sent item have returned verified or duplicate.
    public mutating func confirmed(_ assetID: String, at date: Date = Date()) {
        recent.removeAll { $0.assetID == assetID }
        recent.insert(Confirmation(assetID: assetID, date: date), at: 0)
        if recent.count > 3 { recent.removeLast() }
    }
}

public struct BackupHistoryStore: Sendable {
    private struct Entry: Codable {
        let destination: RunRecord.Destination
        let history: BackupHistory
    }

    private let directory: URL
    private var file: URL { directory.appendingPathComponent("history.json") }

    public init(directory: URL) {
        self.directory = directory.appendingPathComponent("BackupHistory", isDirectory: true)
    }

    private func entries() throws -> [Entry] {
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        return try JSONDecoder().decode([Entry].self, from: Data(contentsOf: file))
    }

    public func load(for pairing: PairedInfo) throws -> BackupHistory {
        try entries().first { $0.destination == RunRecord.Destination(pairing) }?.history ?? BackupHistory()
    }

    public func save(_ history: BackupHistory, for pairing: PairedInfo) throws {
        guard case .success(let address) = ServerAddress.parse(pairing.serverURL),
              address.baseURL.absoluteString == pairing.serverURL, address.pairingCode == nil,
              !pairing.deviceId.isEmpty else { throw CocoaError(.fileWriteInvalidFileName) }
        let destination = RunRecord.Destination(pairing)
        var list = try entries().filter { $0.destination != destination }
        list.insert(Entry(destination: destination, history: history), at: 0)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        #if os(iOS)
        var folder = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        #endif
        try JSONEncoder().encode(Array(list.prefix(5))).write(to: file, options: .atomic)
    }
}
