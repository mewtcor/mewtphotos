// UI models and data source contract for the Obsidian Glass Bento views.
// Pure Foundation/SwiftUI; must never import Photos or PhotosUI (enforced by ci.yml).
import Foundation
import SwiftUI
import MewtPhotosCore

// MARK: - UI Models

public enum MewtItemStatus: String {
    case pending
    /// On the server, whether the last run sent it or an earlier one did.
    case onServer
    case unknown
    case failed
    case unavailable
    /// On the server, but this version cannot confirm every part of it.
    case unconfirmed

    public var label: String {
        switch self {
        case .pending: return "Pending"
        case .onServer: return "On server"
        case .unknown: return "Unchecked"
        case .failed: return "Failed"
        case .unavailable: return "Unavailable"
        case .unconfirmed: return "Check parts"
        }
    }
}

public typealias MewtPhotoAccessState = LibraryAccess

public struct MewtMediaItem: Identifiable, Hashable {
    public let id: String
    public let filename: String
    public let fileExtension: String
    public let sizeText: String
    public let dateText: String
    public let status: MewtItemStatus
    public let resourceParts: [String]
    public let destinationSummary: String
    public let shaSummary: String

    public init(
        id: String,
        filename: String,
        fileExtension: String,
        sizeText: String,
        dateText: String,
        status: MewtItemStatus,
        resourceParts: [String],
        destinationSummary: String,
        shaSummary: String
    ) {
        self.id = id
        self.filename = filename
        self.fileExtension = fileExtension
        self.sizeText = sizeText
        self.dateText = dateText
        self.status = status
        self.resourceParts = resourceParts
        self.destinationSummary = destinationSummary
        self.shaSummary = shaSummary
    }
}

public struct MewtAlertItem: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let detail: String
    public let isError: Bool
    /// Tells two alerts with the same wording apart, such as the same failure in a later run.
    public let occurrence: String

    /// Leaves out `detail`, which can hold file names.
    var seenKey: String { SeenAlerts.key(id: id, title: title, occurrence: occurrence) }

    public init(id: String, title: String, detail: String, isError: Bool, occurrence: String = "") {
        self.id = id
        self.title = title
        self.detail = detail
        self.isError = isError
        self.occurrence = occurrence
    }
}

// MARK: - Data Source Protocol

@MainActor
public protocol MewtPhotosUIDataSource: ObservableObject {
    var thumbnails: ThumbnailProvider? { get }
    var history: BackupHistory { get }
    var historyUnavailable: Bool { get }
    var runFinishedAt: Date? { get }
    var serverName: String { get }
    var serverAddress: String { get }
    var isPaired: Bool { get }
    var isPairingBusy: Bool { get }
    var isQRScannerAvailable: Bool { get }
    var connectionSummary: String { get }
    var pairingErrorText: String? { get }
    var pairingNoticeText: String? { get }

    var photoAccessState: MewtPhotoAccessState { get }
    var photoAccessMessage: String { get }

    var isRecounting: Bool { get }
    var hiddenCount: Int { get }

    var serverArchiveSizeText: String { get }
    var serverFreeSpaceText: String { get }

    var isBackingUp: Bool { get }
    var activeFileName: String { get }
    var activeItemProgressText: String? { get }
    var runProgressPercent: Int? { get }
    var activeFileProgress: Double { get }
    var transferSpeedMBps: Double { get }
    var speedSamples: [Double] { get }

    var presentation: BackupPresentation { get }
    var stopWarning: String? { get }
    var editsNoticeText: String { get }

    var autoBackup247Enabled: Bool { get set }
    var autoBackupStatusText: String { get }

    var mediaItems: [MewtMediaItem] { get }
    var recentItems: [MewtMediaItem] { get }
    var alerts: [MewtAlertItem] { get }
    var logExportURL: URL? { get }
    var appVersionText: String { get }

    func checkConnection()
    func startBackup()
    func stopBackup()
    func retryFailed()
    func retryItem(id: String)
    func recountLibrary()
    func requestPhotoAccess()
    func triggerServerVerify()
    func inspectItemIfNeeded(id: String)
    func saveServerAddress(_ address: String)
    func forgetServer()
    func pair(fromQRPayload payload: String)
    func pairManually(address: String, code: String)
    func onBecameActive()
    func onEnteredBackground()
}

// MARK: - Preview / Mock Data Source

@MainActor
public final class PreviewMewtDataSource: MewtPhotosUIDataSource {
    public var thumbnails: ThumbnailProvider? { nil }
    public let historyUnavailable = false
    public let runFinishedAt: Date? = Date().addingTimeInterval(-1800)
    public var history: BackupHistory {
        var history = BackupHistory()
        if let run = presentation.lastRun, let date = runFinishedAt {
            for item in recentItems.reversed() { history.confirmed(item.id, at: date) }
            history.record(.init(failed ? .attention : .complete, at: date, automatic: true, totals: run.totals))
        }
        return history
    }
    @Published public var serverName: String = "mewtMini"
    @Published public var serverAddress: String = "http://192.168.4.48:8787"
    @Published public var isPaired: Bool = true
    @Published public var isPairingBusy: Bool = false
    @Published public var isQRScannerAvailable: Bool = true
    @Published public var connectionSummary: String = "Connected to mewtMini"
    @Published public var pairingErrorText: String? = nil
    @Published public var pairingNoticeText: String? = nil

    @Published public var photoAccessState: MewtPhotoAccessState = .full
    public var photoAccessMessage: String { photoAccessState.message }

    @Published public var isRecounting: Bool = false
    @Published public var hiddenCount: Int = 0

    @Published public var serverArchiveSizeText: String = "54.0 GB"
    @Published public var serverFreeSpaceText: String = "623.7 GB"

    @Published public var isBackingUp: Bool = false
    @Published public var activeFileName: String = "IMG_8115.MOV"
    @Published public var activeItemProgressText: String? = "1 of 458 originals sent · Sending original…"
    @Published public var runProgressPercent: Int? = 0
    @Published public var activeFileProgress: Double = 0.58
    @Published public var transferSpeedMBps: Double = 44.2
    @Published public var speedSamples: [Double] = [18, 26, 22, 34, 41, 38, 45, 42, 48, 44]

    @Published public var isServerVerifying = false
    @Published public var server: BackupPresentation.Server = .online
    @Published public var failed = false
    private static let snapshot: Coverage = {
        let items = (0..<4889).map {
            LibraryItem(assetId: String($0), fileName: "IMG_\($0).HEIC", kind: .photo,
                        onPhone: true, hidden: false, date: nil)
        }
        return .compare(library: items, held: Set(items.map(\.assetId)))
    }()

    public var presentation: BackupPresentation {
        let totals = RunTotals(considered: 4889, alreadyOnPC: 4812, verified: failed ? 76 : 77,
                               failed: failed ? 1 : 0, unavailable: 0, pending: 0)
        return BackupPresentation(server: isPaired ? server : .unpaired, access: photoAccessState,
                                  comparison: isRecounting ? .checking : .current(Self.snapshot, parts: failed ? .missingCompanion : .confirmed),
                                  transferring: isBackingUp, verifyingArchive: isServerVerifying,
                                  lastRun: .init(status: .finished, totals: totals, belongsToServer: true),
                                  storedFiles: 8241)
    }

    @Published public var stopWarning: String? = nil
    public var editsNoticeText: String = "Edited versions of photos are not backed up yet. Only the originals are sent."
    @Published public var autoBackup247Enabled: Bool = true
    public var autoBackupStatusText: String {
        autoBackup247Enabled
            ? "On · iOS chooses when to run while charging on home Wi-Fi."
            : "Off · Enable for overnight Wi-Fi sync while charging."
    }

    @Published public var mediaItems: [MewtMediaItem] = [
        MewtMediaItem(
            id: "1",
            filename: "IMG_8115.MOV",
            fileExtension: "MOV",
            sizeText: "Video",
            dateText: "Today, 12:35",
            status: .onServer,
            resourceParts: ["IMG_8115.MOV · video · 142.8 MB"],
            destinationSummary: "Verified on server",
            shaSummary: "Confirmed"
        ),
        MewtMediaItem(
            id: "2",
            filename: "IMG_8112.HEIC",
            fileExtension: "HEIC",
            sizeText: "Live Photo",
            dateText: "Nov 24, 18:14",
            status: .onServer,
            resourceParts: [
                "IMG_8112.HEIC · photo · 4.6 MB",
                "IMG_8112.MOV · pairedVideo · 3.1 MB"
            ],
            destinationSummary: "Verified on server",
            shaSummary: "Confirmed"
        ),
        MewtMediaItem(
            id: "4",
            filename: "IMG_8281.DNG",
            fileExtension: "DNG",
            sizeText: "Photo",
            dateText: "Oct 28, 16:22",
            status: .onServer,
            resourceParts: ["IMG_8281.DNG · photo · 41.0 MB"],
            destinationSummary: "Verified on server",
            shaSummary: "Confirmed"
        )
    ]

    public var recentItems: [MewtMediaItem] { Array(mediaItems.filter { $0.status == .onServer }.prefix(3)) }

    @Published public var alerts: [MewtAlertItem] = []

    public var logExportURL: URL? = nil
    public var appVersionText: String = "Version 0.1.0 (build 39) · Git dev"

    public init(checking: Bool = false, transferring: Bool = false,
                server: BackupPresentation.Server = .online, failed: Bool = false) {
        isRecounting = checking
        isBackingUp = transferring
        self.server = server
        self.failed = failed
        if failed {
            mediaItems.insert(MewtMediaItem(id: "failed", filename: "IMG_8120.MOV", fileExtension: "MOV",
                                            sizeText: "Video", dateText: "Oct 20, 23:41", status: .failed,
                                            resourceParts: ["IMG_8120.MOV"], destinationSummary: "Connection dropped",
                                            shaSummary: "Unconfirmed"), at: 0)
            alerts = [.init(id: "failed", title: "One item failed", detail: "Retry IMG_8120.MOV.", isError: true)]
        }
    }

    public func checkConnection() { server = .online }

    public func startBackup() { isBackingUp = true }
    public func stopBackup() { isBackingUp = false }
    public func retryFailed() { isBackingUp = true }
    public func retryItem(id: String) { isBackingUp = true }
    public func recountLibrary() { isRecounting = true }
    public func requestPhotoAccess() { photoAccessState = .full }
    public func triggerServerVerify() { isServerVerifying = true }
    public func inspectItemIfNeeded(id: String) {}
    public func saveServerAddress(_ address: String) { serverAddress = address }
    public func forgetServer() { isPaired = false; isBackingUp = false }
    public func pair(fromQRPayload payload: String) { serverAddress = payload; isPaired = true }
    public func pairManually(address: String, code: String) { serverAddress = address; isPaired = true }
    public func onBecameActive() {}
    public func onEnteredBackground() { isBackingUp = false }
}
