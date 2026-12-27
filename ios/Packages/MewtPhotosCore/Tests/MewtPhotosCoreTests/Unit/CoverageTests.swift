// The coverage comparison: what the PC is missing, what it holds, and what it keeps after a phone deletion (milestone 7).
import Testing
import Foundation
@testable import MewtPhotosCore

private func item(_ id: String) -> LibraryItem {
    LibraryItem(assetId: id, fileName: "\(id).HEIC", kind: .photo, onPhone: true, hidden: false, date: nil)
}

@Suite("Coverage")
struct CoverageTests {
    @Test("lists what the PC does not hold, and counts what it holds beyond the library")
    func compares() {
        let coverage = Coverage.compare(library: [item("A"), item("B"), item("C")], held: ["A", "C", "Z"])
        #expect(coverage.missing == [item("B")])
        #expect(coverage.held == 2)
        #expect(coverage.onPCOnly == 1)
        #expect(coverage.isVerified == false)
    }

    @Test("verified when every library item is on the PC")
    func verified() {
        let coverage = Coverage.compare(library: [item("A")], held: ["A", "Z"])
        #expect(coverage.isVerified)
        #expect(coverage.missing.isEmpty)
        #expect(coverage.onPCOnly == 1)
    }

    @Test("a library that changed during the check is counted again, then left unsettled")
    func settling() {
        let library = [item("A"), item("B")]
        #expect(Coverage.settling(library: library, now: ["B", "A"], attempt: 1) == .settled)
        #expect(Coverage.settling(library: library, now: ["A", "B", "new"], attempt: 1) == .countAgain)
        #expect(Coverage.settling(library: library, now: ["A"], attempt: 2) == .countAgain)
        #expect(Coverage.settling(library: library, now: ["A", "new"], attempt: 2) == .countAgain, "Same count, different photo")
        #expect(Coverage.settling(library: library, now: ["A", "B", "new"], attempt: 3) == .unsettled)
        #expect(Coverage.settling(library: library, now: ["A", "B"], attempt: 3) == .settled)
        #expect(Coverage.settling(library: [], now: [], attempt: 1) == .settled)
    }

    @Test("markingHeld promotes a missing item once and never over-counts")
    func markingHeld() {
        let initial = Coverage.compare(library: [item("A"), item("B")], held: ["A"])
        let updated = initial.markingHeld("B")
        #expect(updated.held == 2)
        #expect(updated.missing.isEmpty)
        #expect(updated.isVerified)
        // Marking an already-held item again is a no-op.
        let again = updated.markingHeld("B")
        #expect(again.held == 2)
    }
}
