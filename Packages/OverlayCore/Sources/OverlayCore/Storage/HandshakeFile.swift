import Foundation

/// Written by the keyboard extension each time it loads, read by the main app
/// to infer (without any public "is my keyboard enabled" API) that the
/// extension has been enabled and granted Full Access, since only then could
/// it have written into the shared App Group container at all.
public struct HandshakeRecord: Codable, Equatable, Sendable {
    public let lastSeenActive: Date

    public init(lastSeenActive: Date) {
        self.lastSeenActive = lastSeenActive
    }
}

public struct HandshakeFile {
    private let url: URL
    private let fileManager: FileManager

    public init(domainPacksRoot: URL, fileManager: FileManager = .default) {
        self.url = domainPacksRoot.appendingPathComponent("keyboardHandshake.json", isDirectory: false)
        self.fileManager = fileManager
    }

    @discardableResult
    public func write(now: Date = Date()) -> Bool {
        let record = HandshakeRecord(lastSeenActive: now)
        guard let data = try? JSONEncoder().encode(record) else { return false }
        let dir = url.deletingLastPathComponent()
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return (try? data.write(to: url, options: .atomic)) != nil
    }

    public func read() -> HandshakeRecord? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(HandshakeRecord.self, from: data)
    }

    /// A recent handshake is treated as confirmation the extension is enabled
    /// and has Full Access, per the onboarding flow's status check.
    public func isRecentlyActive(within interval: TimeInterval = 60 * 60 * 24 * 30, now: Date = Date()) -> Bool {
        guard let record = read() else { return false }
        return now.timeIntervalSince(record.lastSeenActive) <= interval
    }
}
