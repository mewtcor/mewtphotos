// Two originals of one type under one name, against the real server. Methods on ServerContractTests so they
// run in its serialized order.
import Foundation
import Testing
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import MewtPhotosCore

extension ServerContractTests {
    @Test func twoOriginalsOfOneTypeAreBothStoredOnce() async throws {
        let base = try contractBase()
        let client = ServerClient(base: base, transport: URLSessionTransport(session: .shared))
        let key = try await client.pair(code: try await freshPairingCode(base: base), deviceName: "Contract Pair").key
        let support = try await client.pairSupport(known: nil, key: key)
        #expect(support.checksPairs && support.sameNamePairs)

        let asset = "same-name-\(UUID().uuidString)"
        let main = "IMG_\(UUID().uuidString.prefix(8)).JPG"
        let companion = try #require(PhotoParts.companionName(main, main: main, typeExtension: "jpg",
                                                              canNumber: support.sameNamePairs))
        #expect(companion != main)
        // Companion first and without the asset identifier, as the app sends them.
        let parts = [(companion, nil as String?, Data("companion \(asset)".utf8)),
                     (main, asset as String?, Data("main \(asset)".utf8))]

        func run() async throws -> [String] {
            var statuses: [String] = []
            for (name, assetId, data) in parts {
                // Core has no SHA-256 (the app hashes), so the optional hash is left off; the server hashes itself.
                let withHash = try #require(ServerClient.oneShotUploadURL(
                    base: base, filename: name, sessionId: nil, sha256: "", assetId: assetId,
                    pairId: asset, pairName: main))
                var components = try #require(URLComponents(url: withHash, resolvingAgainstBaseURL: false))
                components.queryItems?.removeAll { $0.name == "sha256" }
                let url = try #require(components.url)
                var request = HTTPRequest(method: "POST", url: url, body: data)
                request.headers = ["Authorization": "Bearer \(key.revealForAuthorization())",
                                   "Content-Type": "application/octet-stream"]
                let response = try await URLSessionTransport(session: .shared).send(request)
                #expect(response.status == 200)
                statuses.append(try ServerClient.decodeUploadResult(from: response.body).status)
            }
            return statuses
        }

        let before = try #require(try await client.status(key: key).storedFiles)
        #expect(try await run() == ["verified", "verified"])
        #expect(try await client.status(key: key).storedFiles == before + 2)
        #expect(try await run() == ["duplicate", "duplicate"])
        #expect(try await client.status(key: key).storedFiles == before + 2)
        #expect(try await client.knownAssets(key: key, assetIds: [asset], paired: [asset]) == [true])
    }
}
