/// Which alerts have been read, so the bell's dot means something new. Saved as one key per line.
public struct SeenAlerts: RawRepresentable, Equatable, Sendable {
    private var keys: Set<String> = []

    public init() {}

    public init(rawValue: String) {
        keys = Set(rawValue.split(separator: "\n").map(String.init))
    }

    public var rawValue: String { keys.sorted().joined(separator: "\n") }

    public static func key(id: String, title: String, occurrence: String) -> String {
        "\(id)|\(title)|\(occurrence)".split(whereSeparator: \.isNewline).joined(separator: " ")
    }

    public func hasUnseen(in current: [String]) -> Bool {
        !keys.isSuperset(of: current)
    }

    public mutating func markSeen(_ current: [String]) {
        keys.formUnion(current)
    }

    /// Call only when the list is complete. Alerts that have cleared count as new if they come back.
    public mutating func forgetCleared(current: [String]) {
        keys.formIntersection(current)
    }
}
