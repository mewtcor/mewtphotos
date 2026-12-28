import Foundation
import Testing
@testable import MewtPhotosCore

struct PairSupportTests {
    private func client(_ transport: FakeTransport) -> ServerClient {
        ServerClient(base: URL(string: "http://server.test:8787")!, transport: transport)
    }

    private func status(_ extra: String) -> String {
        #"{"deviceName":"a","serverName":"b","chunkSize":1,"concurrency":1,"maxFileBytes":1\#(extra)}"#
    }

    @Test func anUnreadStatusIsFetchedBeforeDeciding() async throws {
        let transport = FakeTransport([.json(status(#","pairAssetCheck":true,"sameNamePairs":true"#))])
        let support = try await client(transport).pairSupport(known: nil, key: DeviceKey("tok"))
        #expect(support.checksPairs && support.sameNamePairs)
        #expect(await transport.requests().count == 1)
    }

    @Test func aHeldStatusIsUsedWithoutAsking() async throws {
        let transport = FakeTransport([])
        let held = ServerStatus(deviceName: "a", serverName: "b", chunkSize: 1, concurrency: 1,
                                maxFileBytes: 1, pairAssetCheck: true)
        let support = try await client(transport).pairSupport(known: held, key: DeviceKey("tok"))
        #expect(support.checksPairs && !support.sameNamePairs)
        #expect(await transport.requests().isEmpty)
    }

    @Test func anOlderServerChecksNoPairs() async throws {
        let transport = FakeTransport([.json(status(""))])
        let support = try await client(transport).pairSupport(known: nil, key: DeviceKey("tok"))
        #expect(!support.checksPairs && !support.sameNamePairs)
        let parts = BackupPresentation.Parts.afterComparison(hasUnresolved: false,
                                                             pairsChecked: support.checksPairs, completedRun: nil)
        #expect(parts == .identifiersOnly)
    }

    @Test func aFailedReadThrowsInsteadOfPassingAsAnOlderServer() async {
        let transport = FakeTransport([.failure(URLError(.timedOut))])
        let error = await capturedError { _ = try await client(transport).pairSupport(known: nil, key: DeviceKey("tok")) }
        #expect(error != nil)
    }
}
