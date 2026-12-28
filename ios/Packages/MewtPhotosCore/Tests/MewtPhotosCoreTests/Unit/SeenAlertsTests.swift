import Testing
@testable import MewtPhotosCore

@Suite struct SeenAlertsTests {
    private let failed = SeenAlerts.key(id: "failed", title: "2 items failed in last run", occurrence: "100")
    private let offline = SeenAlerts.key(id: "coverage_failed", title: "Coverage check failed", occurrence: "")

    @Test func aReadAlertStaysReadAfterReopening() {
        var seen = SeenAlerts()
        #expect(seen.hasUnseen(in: [failed]))
        seen.markSeen([failed])
        let reopened = SeenAlerts(rawValue: seen.rawValue)
        #expect(!reopened.hasUnseen(in: [failed]))
        #expect(!reopened.hasUnseen(in: []))
    }

    @Test func aNewAlertOrTheSameFailureInALaterRunIsNew() {
        var seen = SeenAlerts()
        seen.markSeen([failed])
        #expect(seen.hasUnseen(in: [failed, offline]))
        #expect(seen.hasUnseen(in: [SeenAlerts.key(id: "failed", title: "2 items failed in last run", occurrence: "200")]))
    }

    @Test func aClearedAlertIsNewWhenItReturns() {
        var seen = SeenAlerts()
        seen.markSeen([failed, offline])
        seen.forgetCleared(current: [failed])
        #expect(!seen.hasUnseen(in: [failed]))
        #expect(seen.hasUnseen(in: [offline]))
    }

    @Test func aMessageWithLineBreaksIsStillOneKey() {
        let key = SeenAlerts.key(id: "pair_error", title: "Server connection", occurrence: "No reply.\nTry again.")
        var seen = SeenAlerts()
        seen.markSeen([key])
        #expect(!SeenAlerts(rawValue: seen.rawValue).hasUnseen(in: [key]))
    }
}
