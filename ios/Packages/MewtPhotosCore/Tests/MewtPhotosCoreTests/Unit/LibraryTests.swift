// Library access rules, the known-assets check, and the pairing changes (Phase 4).
import Testing
import Foundation
@testable import MewtPhotosCore

@Suite("Library access")
struct LibraryAccessTests {
    @Test("only full access may run")
    func onlyFullRuns() {
        #expect(LibraryAccess.full.canRun)
        for access in [LibraryAccess.limited, .denied, .restricted, .notDetermined] {
            #expect(!access.canRun)
        }
    }

    @Test("limited access says plainly that the result is not complete")
    func limitedWarns() {
        #expect(LibraryAccess.limited.message.contains("selected photos only"))
        #expect(LibraryAccess.limited.message.contains("will not show a complete result"))
    }

    @Test("every state has its own words")
    func messagesDiffer() {
        let all: [LibraryAccess] = [.full, .limited, .denied, .restricted, .notDetermined]
        #expect(Set(all.map(\.message)).count == all.count)
    }
}

/// The items of an `/assets/check` request, as identifier to `paired` flag. A missing flag reads as false.
private func pairFlags(_ body: Data?) throws -> [String: Bool] {
    struct Body: Decodable {
        struct Item: Decodable { let assetId: String; let paired: Bool? }
        let items: [Item]
    }
    let items = try JSONDecoder().decode(Body.self, from: try #require(body)).items
    return Dictionary(uniqueKeysWithValues: items.map { ($0.assetId, $0.paired ?? false) })
}

@Suite("Known assets")
struct KnownAssetsTests {
    @Test("answers come back in the same order as the identifiers")
    func order() async throws {
        let fake = FakeTransport([.json(#"{"known":[true,false]}"#)])
        let client = ServerClient(base: URL(string: "http://127.0.0.1:8787")!, transport: fake)
        let known = try await client.knownAssets(key: DeviceKey("tok"), assetIds: ["A", "B"])
        #expect(known == [true, false])
        let sent = await fake.requests()
        #expect(sent.count == 1)
        #expect(sent.first?.url.path == "/api/v1/assets/check")
    }

    @Test("an answer for a different number of items is refused")
    func mismatch() async {
        let fake = FakeTransport([.json(#"{"known":[true]}"#)])
        let client = ServerClient(base: URL(string: "http://127.0.0.1:8787")!, transport: fake)
        let error = await capturedError { _ = try await client.knownAssets(key: DeviceKey("tok"), assetIds: ["A", "B"]) }
        #expect(error != nil)
    }

    @Test("no identifiers means no request")
    func empty() async throws {
        let fake = FakeTransport([])
        let client = ServerClient(base: URL(string: "http://127.0.0.1:8787")!, transport: fake)
        #expect(try await client.knownAssets(key: DeviceKey("tok"), assetIds: []).isEmpty)
        #expect(await fake.requests().isEmpty)
    }

    @Test("paired identifiers include paired flag in request body")
    func pairedFlag() async throws {
        let fake = FakeTransport([.json(#"{"known":[true,false]}"#)])
        let client = ServerClient(base: URL(string: "http://127.0.0.1:8787")!, transport: fake)
        let known = try await client.knownAssets(key: DeviceKey("tok"), assetIds: ["A", "B"], paired: ["A"])
        #expect(known == [true, false])
        let sent = await fake.requests().first?.body
        #expect(try pairFlags(sent) == ["A": true, "B": false])
    }

    @Test("a held pair without its companion is not counted as held")
    func incompletePairs() async throws {
        let fake = FakeTransport([.json(#"{"known":[false,true]}"#)])
        let client = ServerClient(base: URL(string: "http://127.0.0.1:8787")!, transport: fake)
        let held = try await client.removingIncompletePairs(from: ["photo", "live", "raw"],
                                                            pairs: ["live", "raw", "notHeld"], key: DeviceKey("tok"))
        #expect(held == ["photo", "raw"])
        // Without the flag the server checks only the main file, and an incomplete pair would count as backed up.
        let sent = await fake.requests().first?.body
        #expect(try pairFlags(sent) == ["live": true, "raw": true])
    }

    @Test("a failed pair check throws instead of keeping the held list")
    func pairCheckFailure() async {
        let fake = FakeTransport([.json(#"{"known":[]}"#)])
        let client = ServerClient(base: URL(string: "http://127.0.0.1:8787")!, transport: fake)
        let error = await capturedError {
            _ = try await client.removingIncompletePairs(from: ["live"], pairs: ["live"], key: DeviceKey("tok"))
        }
        #expect(error != nil)
    }
}

@Suite("PC count for this iPhone")
struct StoredCountTests {
    @Test("reads the count the PC reports")
    func reads() async throws {
        let fake = FakeTransport([.json(#"{"stored":117}"#)])
        let client = ServerClient(base: URL(string: "http://127.0.0.1:8787")!, transport: fake)
        #expect(try await client.storedAssetCount(key: DeviceKey("tok")) == 117)
        #expect(await fake.requests().first?.url.path == "/api/v1/assets/count")
    }
}
