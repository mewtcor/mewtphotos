// The library check: what photo access allows, and how many items the PC does not have yet. Nothing is sent
// to the PC except asset identifiers, and nothing is written to the library. This file and DiagnosticsView.swift
// are the only ones allowed to import Photos (see ci.yml).
import SwiftUI
import UIKit
import Photos
import MewtPhotosCore

/// Local display images only. PhotoKit remains the source of truth even on a cache hit.
@MainActor
public final class ThumbnailProvider: NSObject, ObservableObject, PHPhotoLibraryChangeObserver {
    @Published private(set) var generation = UUID()
    private let cache = NSCache<NSString, UIImage>()
    private let manager = PHImageManager.default()
    private var requests: [UUID: PHImageRequestID] = [:]
    private var observing = false

    override init() {
        super.init()
        cache.countLimit = 72
        cache.totalCostLimit = 20 * 1024 * 1024
    }

    nonisolated public func photoLibraryDidChange(_ changeInstance: PHChange) {
        Task { @MainActor [weak self] in self?.invalidate() }
    }

    func invalidate() {
        let pending = requests.values
        requests.removeAll()
        for request in pending { manager.cancelImageRequest(request) }
        cache.removeAllObjects()
        generation = UUID()
    }

    private func visibleAsset(_ id: String) -> PHAsset? {
        guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized,
              let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject,
              !asset.isHidden else { return nil }
        return asset
    }

    func cancel(_ token: UUID) {
        if let request = requests.removeValue(forKey: token) { manager.cancelImageRequest(request) }
    }

    func load(_ id: String, token: UUID, deliver: @escaping @MainActor (UIImage) -> Void) {
        guard let asset = visibleAsset(id) else { return }
        if !observing {
            PHPhotoLibrary.shared().register(self)
            observing = true
        }
        if let cached = cache.object(forKey: id as NSString) {
            deliver(cached)
            return
        }
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = false
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .exact
        requests[token] = manager.requestImage(for: asset, targetSize: CGSize(width: 336, height: 336),
                                               contentMode: .aspectFill, options: options) { [weak self] image, _ in
            Task { @MainActor in
                guard let self, self.requests.removeValue(forKey: token) != nil,
                      let image, self.visibleAsset(id) != nil else { return }
                let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? 336 * 336 * 4
                self.cache.setObject(image, forKey: id as NSString, cost: cost)
                deliver(image)
            }
        }
    }
}

private struct ThumbnailKey: EnvironmentKey {
    static let defaultValue: ThumbnailProvider? = nil
}

extension EnvironmentValues {
    var thumbnailProvider: ThumbnailProvider? {
        get { self[ThumbnailKey.self] }
        set { self[ThumbnailKey.self] = newValue }
    }
}

struct AssetThumbnail<Placeholder: View>: View {
    let assetID: String?
    @ViewBuilder let placeholder: () -> Placeholder
    @Environment(\.thumbnailProvider) private var provider

    var body: some View {
        if let provider, let assetID {
            VisibleThumbnail(provider: provider, assetID: assetID, placeholder: placeholder)
                .id(assetID)
        } else {
            placeholder()
        }
    }
}

private struct VisibleThumbnail<Placeholder: View>: View {
    @ObservedObject var provider: ThumbnailProvider
    let assetID: String
    let placeholder: () -> Placeholder
    @State private var image: UIImage?
    @State private var token = UUID()
    @State private var generation: UUID?
    @State private var visible = false

    var body: some View {
        ZStack {
            if let image, generation == provider.generation {
                GeometryReader { proxy in
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                }
            } else {
                placeholder()
            }
        }
        .onAppear { visible = true; load() }
        .onChange(of: provider.generation) { _, _ in if visible { load() } }
        .onDisappear {
            visible = false
            provider.cancel(token)
            image = nil
        }
    }

    private func load() {
        provider.cancel(token)
        token = UUID()
        generation = provider.generation
        image = nil
        provider.load(assetID, token: token) { image = $0 }
    }
}

@MainActor
@Observable
final class LibraryModel {
    private(set) var access: LibraryAccess = .notDetermined
    private(set) var countText: String?
    private(set) var counting = false

    /// Reads the permission again and, with full access, counts what the PC does not have yet. Runs at the
    /// start of each check and when the app becomes active, so a change made in Settings is noticed.
    func refresh(connection: PairedConnection?) async {
        access = Self.map(PHPhotoLibrary.authorizationStatus(for: .readWrite))
        guard access.canRun else {
            countText = nil
            return
        }
        guard let connection else {
            countText = "Pair with your server to see what is not on it yet."
            return
        }
        counting = true
        defer { counting = false }
        // ponytail: the identifiers are read on the main thread; a very large library may stall for a moment.
        let ids = Self.libraryIdentifiers()
        do {
            let known = try await connection.client.knownAssets(key: connection.key, assetIds: ids)
            countText = "\(known.filter { !$0 }.count) of \(ids.count) items are not on the server yet."
        } catch {
            countText = "Could not check with the server. Make sure it is reachable, then count again."
        }
    }

    func requestAccess() async {
        access = Self.map(await PHPhotoLibrary.requestAuthorization(for: .readWrite))
    }

    static func map(_ status: PHAuthorizationStatus) -> LibraryAccess {
        switch status {
        case .authorized: return .full
        case .limited: return .limited
        case .denied: return .denied
        case .restricted: return .restricted
        case .notDetermined: return .notDetermined
        @unknown default: return .denied
        }
    }

    /// The whole library, newest first. Hidden items and every burst frame are included. Shared-album items
    /// that are not in the library, and Recently Deleted items, are not in this fetch, so they are left out.
    static func libraryIdentifiers() -> [String] {
        let options = PHFetchOptions()
        options.includeHiddenAssets = true
        options.includeAllBurstAssets = true
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        var ids: [String] = []
        PHAsset.fetchAssets(with: options).enumerateObjects { asset, _, _ in
            ids.append(asset.localIdentifier)
        }
        return ids
    }
}

struct LibraryView: View {
    let pairing: AppModel
    @State private var model = LibraryModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Screen {
            Panel("Photo access") {
                HStack(alignment: .top, spacing: 12) {
                    IconBadge(systemName: model.access.canRun ? "lock.open.fill" : "lock.fill",
                              tint: model.access.canRun ? Theme.good : Theme.warn)
                    Text(model.access.message)
                        .foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if model.access == .notDetermined {
                    Button("Allow Access") {
                        Task {
                            await model.requestAccess()
                            await refresh()
                        }
                    }
                    .buttonStyle(.primary)
                } else if !model.access.canRun {
                    Button("Open Settings") { openSettings() }
                        .buttonStyle(.secondary)
                }
            }
            Panel("Not on the server yet") {
                if let countText = model.countText {
                    Text(countText)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if model.counting {
                    ProgressView().tint(Theme.accent)
                }
                Button("Count again") {
                    Task { await refresh() }
                }
                .buttonStyle(.secondary)
                .disabled(!model.access.canRun || model.counting)
            }
        }
        .navigationTitle("Library")
        .task { await refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refresh() } }
        }
    }

    private func refresh() async {
        await model.refresh(connection: await pairing.connection())
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
