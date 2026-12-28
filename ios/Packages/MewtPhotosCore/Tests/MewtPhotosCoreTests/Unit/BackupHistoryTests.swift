import Foundation
import Testing
@testable import MewtPhotosCore

struct BackupHistoryTests {
    private func pairing(_ device: String, port: Int = 8787) -> PairedInfo {
        PairedInfo(serverName: "Test", serverURL: "http://mini.local:\(port)", deviceId: device, deviceName: "Test")
    }

    private func run(_ outcome: ItemOutcome) -> RunRecord {
        var record = RunRecord(startedAt: .distantPast, entries: [
            RunEntry(assetId: "A", fileName: "private.heic", date: nil, outcome: outcome)
        ])
        if !record.finishIfDone(at: Date(timeIntervalSince1970: 1234)) { record.stop() }
        return record
    }

    @Test func completionOrderSurvivesRelaunchWithoutChangingRunStore() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let saved = run(.pending)
        let resume = RunStore(directory: dir)
        try resume.save(saved)
        let store = BackupHistoryStore(directory: dir)
        var history = BackupHistory()
        for id in ["D", "A", "B", "C", "A"] { history.confirmed(id) }
        history.record(.ended(id: UUID(), run: saved, automatic: true, confirmed: false))
        try store.save(history, for: pairing("A"))
        let reopened = try BackupHistoryStore(directory: dir).load(for: pairing("A"))
        #expect(reopened.recentIDs == ["A", "C", "B"])
        #expect(reopened.lastAutomatic?.outcome == .stopped)
        #expect(reopened.lastSuccess == nil)
        #expect(try store.load(for: pairing("B")) == BackupHistory())
        #expect(try store.load(for: pairing("A", port: 8788)) == BackupHistory())
        #expect(resume.load() == saved)
        let data = try Data(contentsOf: dir.appendingPathComponent("BackupHistory/history.json"))
        #expect(!String(decoding: data, as: UTF8.self).contains("private.heic"))
        for i in 1...5 { try store.save(history, for: pairing(String(i))) }
        #expect(try store.load(for: pairing("A")) == BackupHistory())
        #expect(try store.load(for: pairing("5")) == history)
    }

    @Test func feedbackFollowsOnlyLiveManualChanges() {
        let id = UUID()
        let now = Date()
        func event(_ outcome: BackupHistory.Outcome, at date: Date? = nil, automatic: Bool = false) -> BackupHistory.Event {
            .init(outcome, at: date ?? now, id: id, automatic: automatic)
        }
        func feedback(_ old: [BackupHistory.Event], _ new: [BackupHistory.Event]) -> BackupHistory.Feedback? {
            BackupHistory.feedback(from: old, to: new, now: now)
        }
        let started = event(.started)
        #expect(feedback([], [started]) == .started)
        #expect(feedback([started], [event(.stopped)]) == .stopped)
        #expect(feedback([started], [event(.complete)]) == .completed)
        // A recount in between must not hide the end of the run.
        #expect(feedback([.init(.checked, at: now), started], [event(.complete)]) == .completed)

        #expect(feedback([started], [started]) == nil)
        #expect(feedback([started], [event(.attention)]) == nil)
        #expect(feedback([], [event(.checked)]) == nil)
        // Saved history loading at launch or after a server switch.
        #expect(feedback([], [event(.complete)]) == nil)
        #expect(feedback([], [event(.stopped)]) == nil)
        #expect(feedback([], [event(.started, at: now.addingTimeInterval(-60))]) == nil)
        // Overnight runs stay silent.
        let automatic = event(.started, automatic: true)
        #expect(feedback([], [automatic]) == nil)
        #expect(feedback([automatic], [event(.complete, automatic: true)]) == nil)
    }

    @Test func onlyConfirmedCompletionAdvancesLastSuccess() {
        var history = BackupHistory()
        let id = UUID()
        history.record(.init(.started, id: id))
        let success = run(.verified)
        history.record(.ended(id: id, run: success, automatic: false, confirmed: true))
        #expect(history.events.count == 1)
        #expect(history.lastSuccess == success.finishedAt)
        for outcome in [ItemOutcome.failed("failure"), .unavailable("offline"), .pending] {
            let event = BackupHistory.Event.ended(id: UUID(), run: run(outcome), automatic: false, confirmed: true)
            #expect(event.outcome == (outcome == .pending ? .stopped : .attention))
            history.record(event)
        }
        var legacy = success
        legacy.finishedAt = nil
        #expect(BackupHistory.Event.ended(id: UUID(), run: legacy, automatic: false, confirmed: true).outcome == .finished)
        let unconfirmed = BackupHistory.Event.ended(id: UUID(), run: success, automatic: false, confirmed: false)
        #expect(unconfirmed.outcome == .finished)
        history.record(.init(.skippedOffline, automatic: true))
        for _ in 0..<30 { history.record(.init(.failed)) }
        history.record(.init(.checked))
        history.record(.init(.checkFailed))
        #expect(history.events.count == 20)
        #expect(history.events.filter { $0.outcome == .checked }.isEmpty)
        #expect(history.lastSuccess == success.finishedAt)
        #expect(history.lastAutomatic?.outcome == .skippedOffline)
    }

    @Test func retryReplacesOnlyItsOwnStart() {
        var history = BackupHistory()
        var saved = run(.failed("offline"))
        let failed = BackupHistory.Event.ended(id: UUID(), run: saved, automatic: false, confirmed: false)
        history.record(failed)
        #expect(saved.retryFailed() == 1)
        let retry = UUID()
        history.record(.init(.started, id: retry))
        #expect(history.lastSuccess == nil)
        saved.record(.verified, at: 0)
        saved.finishIfDone(at: Date(timeIntervalSince1970: 4567))
        history.record(.ended(id: retry, run: saved, automatic: false, confirmed: true))
        #expect(history.events.map(\.outcome) == [.complete, .attention])
        #expect(history.lastSuccess == saved.finishedAt)
    }

    @Test func malformedHistoryIsNotOverwritten() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BackupHistoryStore(directory: dir)
        try store.save(BackupHistory(), for: pairing("A"))
        let file = dir.appendingPathComponent("BackupHistory/history.json")
        let damaged = Data("broken".utf8)
        try damaged.write(to: file)
        #expect(throws: (any Error).self) { try store.save(BackupHistory(), for: pairing("B")) }
        #expect(try Data(contentsOf: file) == damaged)
    }

    @Test func relaunchResumesOnlyTheSamePairing() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = RunStore(directory: dir)
        let a = RunRecord.Destination(pairing("A"))
        let b = RunRecord.Destination(pairing("B"))
        let item = LibraryItem(assetId: "common", fileName: "A.jpg", kind: .photo, onPhone: true, hidden: false, date: nil)
        let extra = LibraryItem(assetId: "old", fileName: "B.jpg", kind: .photo, onPhone: true, hidden: false, date: nil)
        let plan = BackupPlanner.plan([item, extra], alreadyOnPC: ["common"])
        var original = RunRecord.open(existing: nil, plan: plan, at: Date(), destination: a)
        original.stop()
        try store.save(original)
        let restored = try #require(store.load())
        let same = RunRecord.open(existing: restored, plan: plan, at: Date(), destination: a)
        #expect(same.nextPending == 1)
        #expect(same.previousSuccessesConfirmed(by: ["common"]))
        #expect(!same.previousSuccessesConfirmed(by: []))
        let other = RunRecord.open(existing: restored, plan: [(item, .send)], at: Date(), destination: b)
        #expect(other.destination == b)
        #expect(other.entries.map(\.assetId) == ["common"])
        #expect(other.nextPending == 0)
        try store.save(RunRecord.start(plan, at: Date()))
        let legacy = try #require(store.load())
        #expect(legacy.destination == nil)
        let fresh = RunRecord.open(existing: legacy, plan: [(item, .send)], at: Date(), destination: a)
        #expect(fresh.nextPending == 0)
        #expect(fresh.entries.count == 1)
    }

    @Test func freshRecheckAllowsResumeWithANewerPhotoFirst() {
        let destination = RunRecord.Destination(pairing("A"))
        let items = ["A", "B", "C"].map {
            LibraryItem(assetId: $0, fileName: $0, kind: .photo, onPhone: true, hidden: false, date: nil)
        }
        var saved = RunRecord.open(existing: nil, plan: [(items[0], .alreadyOnPC), (items[1], .send)],
                                   at: Date(), destination: destination)
        saved.stop()
        let newestFirst = Array(items.reversed())
        let plan = BackupPlanner.plan(newestFirst, alreadyOnPC: ["A"])
        var resumed = RunRecord.open(existing: saved, plan: plan, at: Date(), destination: destination)
        let stale = !resumed.previousSuccessesConfirmed(by: ["A"])
        resumed.record(.verified, at: 1)
        resumed.record(.verified, at: 2)
        resumed.finishIfDone(at: Date())
        let parts = BackupPresentation.Parts.afterBackup(resumed, resumed: stale, plannedPairs: [],
                                                        library: newestFirst, currentPairs: [])
        #expect(parts == .confirmed)
        let duplicate = [items[0], items[0], items[1]]
        #expect(BackupPresentation.Parts.afterBackup(resumed, resumed: stale, plannedPairs: [],
                                                    library: duplicate, currentPairs: []) == .identifiersOnly)
    }
}
