import Testing
import Foundation
@testable import MewtPhotosCore

struct BackupPresentationTests {
    private func item(_ id: String) -> LibraryItem {
        LibraryItem(assetId: id, fileName: "\(id).jpg", kind: .photo, onPhone: true, hidden: false, date: nil)
    }

    private func coverage(_ count: Int, held: Int, serverOnly: Int = 0) -> Coverage {
        let library = (0..<count).map { item("asset-\($0)") }
        let ids = Set((0..<held).map { "asset-\($0)" } + (0..<serverOnly).map { "server-only-\($0)" })
        return .compare(library: library, held: ids)
    }

    private func run(_ status: RunStatus, _ already: Int, _ verified: Int, failed: Int = 0,
                     unavailable: Int = 0, pending: Int = 0, belongs: Bool = true) -> BackupPresentation.Run {
        .init(status: status,
              totals: .init(considered: already + verified + failed + unavailable + pending,
                            alreadyOnPC: already, verified: verified, failed: failed,
                            unavailable: unavailable, pending: pending),
              belongsToServer: belongs)
    }

    @Test func checkingKeepsThe4889ItemRunSeparateFromTodaysCoverage() {
        let previous = run(.finished, 4812, 77)
        let result = BackupPresentation(server: .online, access: .full, comparison: .checking,
                                        lastRun: previous, storedFiles: 8241)

        #expect(result.state == .checking)
        #expect(result.actions == [.verifyArchive])
        #expect(result.primaryAction == nil)
        #expect(result.lastRun?.totals.considered == 4889)
        #expect(result.libraryTotal == nil)
        #expect(result.matchedCount == nil)
        #expect(result.storedFiles == 8241)
        #expect(result.lastRun == previous)
    }

    @Test func failedCheckDoesNotReuseStaleCoverageAsCurrent() {
        let retained = coverage(2, held: 2)
        let failed = BackupPresentation.Comparison(snapshot: retained, scopeMatches: true, checking: false,
                                                   failed: true, parts: .confirmed)
        let result = BackupPresentation(server: .online, access: .full, comparison: failed,
                                        lastRun: run(.finished, 4812, 77), storedFiles: 8241)

        #expect(result.state == .checkFailed)
        #expect(result.libraryTotal == nil)
        #expect(result.matchedCount == nil)
        #expect(result.actions.contains(.recount))
        #expect(result.primaryAction == .recount)
    }

    @Test func serverAndAccessProblemsInvalidateComparisonCounts() {
        let fresh = coverage(3, held: 2)
        let offline = BackupPresentation(server: .offline, access: .full,
                                         comparison: .current(fresh, parts: .confirmed))
        let denied = BackupPresentation(server: .online, access: .limited,
                                        comparison: .current(fresh, parts: .confirmed))
        let repair = BackupPresentation(server: .repair(.keyRejected), access: .full,
                                        comparison: .current(fresh, parts: .confirmed))

        #expect(offline.state == .offline)
        #expect(offline.libraryTotal == nil)
        #expect(offline.actions.contains(.openServer))
        #expect(denied.state == .access(.limited))
        #expect(denied.libraryTotal == nil)
        #expect(!denied.actions.contains(.backUp))
        #expect(repair.state == .repair)
        #expect(repair.actions == [.pair])
        #expect(repair.libraryTotal == nil)
    }

    @Test func emptyLibraryAndServerOnlyItemsKeepTheirScopes() {
        let empty = BackupPresentation(server: .online, access: .full,
                                       comparison: .current(coverage(0, held: 0), parts: .confirmed))
        let serverOnly = BackupPresentation(server: .online, access: .full,
                                            comparison: .current(coverage(2, held: 2, serverOnly: 4), parts: .confirmed))

        #expect(empty.state == .empty)
        #expect(empty.libraryTotal == 0)
        #expect(empty.matchedCount == 0)
        #expect(empty.actions.contains(.recount))
        #expect(serverOnly.state == .complete)
        #expect(serverOnly.libraryTotal == 2)
        #expect(serverOnly.matchedCount == 2)
        #expect(serverOnly.serverOnlyCount == 4)
    }

    @Test func identifierMatchesAndMissingCompanionsDoNotClaimCompleteProtection() {
        let identifiers = BackupPresentation(server: .online, access: .full,
                                             comparison: .current(coverage(2, held: 2), parts: .identifiersOnly))
        let missingCompanion = BackupPresentation(server: .online, access: .full,
                                                  comparison: .current(coverage(2, held: 2), parts: .missingCompanion))
        let confirmed = BackupPresentation(server: .online, access: .full,
                                           comparison: .current(coverage(2, held: 2), parts: .confirmed))

        #expect(identifiers.state == .matched)
        #expect(identifiers.primaryAction == .backUp)
        #expect(identifiers.matchedCount == 2)
        #expect(identifiers.actions.contains(.backUp))
        #expect(missingCompanion.state == .pending)
        #expect(missingCompanion.actions.contains(.backUp))
        #expect(confirmed.state == .complete)
        #expect(confirmed.actions.contains(.verifyArchive))
    }

    @Test func pendingStoppedAndActiveRunsHaveDistinctActions() {
        let pending = BackupPresentation(server: .online, access: .full, comparison: .unknown,
                                         lastRun: run(.running, 1, 1, pending: 2))
        let stopped = BackupPresentation(server: .online, access: .full, comparison: .unknown,
                                         lastRun: run(.stopped, 1, 1, pending: 2))
        let active = BackupPresentation(server: .online, access: .full,
                                        comparison: .current(coverage(4, held: 4), parts: .confirmed),
                                        transferring: true, lastRun: run(.running, 1, 1, pending: 2))

        #expect(pending.state == .pending)
        #expect(pending.actions.contains(.backUp))
        #expect(stopped.state == .stopped)
        #expect(stopped.actions.contains(.backUp))
        #expect(active.state == .transferring)
        #expect(active.actions.contains(.stop))
        #expect(!active.actions.contains(.backUp))
    }

    @Test func failedAndUnavailableRunsNeedAttentionAndOnlyFailuresCanRetry() {
        let failed = BackupPresentation(server: .online, access: .full, comparison: .unknown,
                                        lastRun: run(.finished, 1, 1, failed: 1))
        let unavailable = BackupPresentation(server: .online, access: .full, comparison: .unknown,
                                             lastRun: run(.finished, 1, 1, unavailable: 1))
        let both = BackupPresentation(server: .online, access: .full, comparison: .unknown,
                                      lastRun: run(.finished, 1, 1, failed: 1, unavailable: 1))

        #expect(failed.state == .attention)
        #expect(failed.primaryAction == .retryFailed)
        #expect(failed.actions.contains(.retryFailed))
        #expect(unavailable.state == .attention)
        #expect(!unavailable.actions.contains(.retryFailed))
        #expect(both.actions.contains(.retryFailed))
    }

    @Test func archiveVerificationIsIndependentAndUnscopedRunsAreHistoryOnly() {
        let checkingArchive = BackupPresentation(server: .online, access: .full,
                                                 comparison: .current(coverage(1, held: 1), parts: .confirmed),
                                                 verifyingArchive: true)
        let unscoped = run(.finished, 3, 1, failed: 1, belongs: false)
        let result = BackupPresentation(server: .online, access: .full, comparison: .unknown, lastRun: unscoped)

        #expect(checkingArchive.state == .complete)
        #expect(checkingArchive.verifyingArchive)
        #expect(!checkingArchive.actions.contains(.verifyArchive))
        #expect(result.lastRun == unscoped)
        #expect(!result.actions.contains(.retryFailed))
        #expect(result.state == .unknown)
    }

    @Test func activeTransferOwnsStopEvenWhenPrerequisitesChange() {
        let result = BackupPresentation(server: .offline, access: .denied, transferring: true)
        #expect(result.state == .transferring)
        #expect(result.actions == [.stop])
        #expect(result.primaryAction == .stop)
        #expect(result.access == .denied)
        #expect(result.server == .offline)
    }

    @Test func prerequisitesDoNotImplyReachability() {
        let unpaired = BackupPresentation(server: .unpaired, access: .notDetermined)
        #expect(unpaired.actions == [.pair])
        let unknown = BackupPresentation(server: .unknown, access: .full)
        #expect(unknown.state == .connectionUnknown)
        #expect(unknown.actions == [.openServer])
        for access in [LibraryAccess.notDetermined, .restricted, .denied, .limited] {
            let result = BackupPresentation(server: .online, access: access)
            #expect(result.state == .access(access))
            #expect(result.actions.contains(access == .notDetermined ? .requestAccess : .explainAccess))
            #expect(result.actions.contains(.verifyArchive))
        }
    }

    @Test func missingOriginalOverridesPreviousSuccess() {
        let result = BackupPresentation(server: .online, access: .full,
                                        comparison: .current(coverage(3, held: 2, serverOnly: 1), parts: .confirmed),
                                        lastRun: run(.finished, 3, 0))
        #expect(result.state == .pending)
        #expect(result.libraryTotal == 3)
        #expect(result.matchedCount == 2)
        #expect(result.actions.contains(.backUp))
    }

    @Test func changedServerOrRestoredAccessRequiresANewSnapshot() {
        let old = coverage(4, held: 4)
        let stale = BackupPresentation.Comparison(snapshot: old, scopeMatches: false, checking: false,
                                                  failed: false, parts: .confirmed)
        let result = BackupPresentation(server: .online, access: .full, comparison: stale)
        #expect(result.state == .unknown)
        #expect(result.matchedCount == nil)
        #expect(result.actions.contains(.recount))
    }

    @Test func onlyFreshPartConfirmationSupersedesHistoricalFailures() {
        let previous = run(.finished, 2, 0, failed: 1)
        let snapshot = coverage(3, held: 3)
        let matches = BackupPresentation.Comparison(snapshot: snapshot, scopeMatches: true,
                                                    checking: false, failed: false)
        let incomplete = BackupPresentation(server: .online, access: .full, comparison: matches, lastRun: previous)
        #expect(incomplete.state == .attention)
        #expect(incomplete.actions.contains(.retryFailed))
        let current = BackupPresentation(server: .online, access: .full,
                                         comparison: .current(snapshot, parts: .confirmed), lastRun: previous)
        #expect(current.state == .complete)
        #expect(current.lastRun == previous)
        #expect(!current.actions.contains(.retryFailed))
    }

    @Test func failedRefreshPreservesRecoveryActionsAndStopReason() {
        let saved = BackupPresentation.Run(status: .stopped, totals: .tally([.failed("network"), .pending]),
                                           stopReason: "Backgrounded", belongsToServer: true)
        let result = BackupPresentation(server: .online, access: .full, comparison: .failed, lastRun: saved)
        #expect(result.state == .checkFailed)
        #expect(result.lastRun?.stopReason == "Backgrounded")
        #expect(result.actions.contains(.retryFailed))
        #expect(result.actions.contains(.backUp))
    }

    @Test func oneStoredCompanionCannotProveAnUnsupportedPairIsComplete() {
        let supports = BackupPresentation.Parts.supports
        #expect(supports(.photo, 0, false, true))
        #expect(supports(.photo, 1, false, true))
        #expect(supports(.livePhoto, 1, true, true))
        #expect(supports(.photo, 1, true, true), "A Live Photo with Live turned off keeps its video")
        #expect(!supports(.photo, 2, true, true))
        #expect(!supports(.photo, 1, true, false))
        #expect(!supports(.video, 1, true, true))
        #expect(!supports(.livePhoto, 0, false, true))
        #expect(!supports(.livePhoto, 1, false, true))
        #expect(!supports(.livePhoto, 2, true, true))
        #expect(!supports(.photo, 2, false, true))
        #expect(!supports(.photo, 1, false, false))
    }

    @Test func aRecountCanConfirmPartsOnlyWhenTheServerCheckedPairs() {
        let parts = BackupPresentation.Parts.afterComparison
        #expect(parts(false, true, nil) == .confirmed)
        #expect(parts(false, true, .identifiersOnly) == .confirmed)
        #expect(parts(false, false, nil) == .identifiersOnly)
        #expect(parts(false, false, .confirmed) == .confirmed)
        #expect(parts(true, true, .confirmed) == .missingCompanion)

        let library = [item("a"), item("live")]
        func state(held: Set<String>) -> BackupPresentation.State {
            BackupPresentation(server: .online, access: .full,
                               comparison: .current(.compare(library: library, held: held), parts: parts(false, true, nil))).state
        }
        #expect(state(held: ["a", "live"]) == .complete)
        #expect(state(held: ["a"]) == .pending)
    }

    @Test func runProgressCountsOnlyConfirmedOriginals() {
        #expect(RunTotals.tally([.alreadyOnPC, .verified, .pending, .pending]).progressText == "1 of 3 originals sent")
        #expect(RunTotals.tally([.verified, .failed("network"), .pending]).progressText
                == "1 of 3 originals sent · 1 not sent")
        #expect(RunTotals.tally([.verified, .pending]).progressText(phase: "Uploading…")
                == "1 of 2 originals sent · Uploading…")
        #expect(RunTotals.tally([.alreadyOnPC, .verified]).progressText(phase: "Uploading…")
                == "1 of 1 originals sent · Finishing…")
    }

    @Test func runPercentMatchesTheSentCount() {
        func percent(_ verified: Int, _ failed: Int = 0, of toSend: Int) -> Int? {
            RunTotals(considered: toSend + 5, alreadyOnPC: 5, verified: verified, failed: failed,
                      unavailable: 0, pending: toSend - verified - failed).progressPercent
        }
        #expect(percent(0, of: 40) == 0)
        #expect(percent(12, of: 40) == 30)
        #expect(percent(29, of: 100) == 29)
        // One original short never reads as done, and a failed one is not counted as sent.
        #expect(percent(999, of: 1000) == 99)
        #expect(percent(38, 2, of: 40) == 95)
        #expect(percent(40, of: 40) == 100)
        #expect(percent(0, of: 0) == nil)
    }

    @Test func onlyANewRunWithUnchangedOriginalsCanConfirmParts() {
        let live = LibraryItem(assetId: "live", fileName: "live.heic", kind: .livePhoto,
                               onPhone: true, hidden: false, date: nil)
        let library = [live, item("raw")]
        let pairs: Set<String> = ["live", "raw"]
        var record = RunRecord.start(BackupPlanner.plan(library, alreadyOnPC: ["live"]), at: Date())
        func evidence(resumed: Bool = false) -> BackupPresentation.Parts {
            .afterBackup(record, resumed: resumed, plannedPairs: pairs, library: library, currentPairs: pairs)
        }
        #expect(evidence() == .identifiersOnly)
        record.record(.verified, at: 1)
        record.finishIfDone(at: Date())
        #expect(evidence() == .confirmed)
        #expect(evidence(resumed: true) == .identifiersOnly)
        #expect(BackupPresentation.Parts.afterBackup(record, resumed: false, plannedPairs: pairs,
                                                    library: library, currentPairs: ["live"]) == .identifiersOnly)
        #expect(BackupPresentation.Parts.afterBackup(record, resumed: false, plannedPairs: pairs,
                                                    library: [live, item("new")], currentPairs: pairs) == .identifiersOnly)
        #expect(BackupPresentation.Parts.afterBackup(record, resumed: false, plannedPairs: ["raw"],
                                                    library: library, currentPairs: ["raw"]) == .missingCompanion)
        record.record(.failed("companion upload failed"), at: 1)
        #expect(evidence() == .identifiersOnly)
    }
}
