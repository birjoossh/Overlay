import Foundation

public enum AppGroupConstants {
    public static let appGroupID = "group.com.bg.overlay.app.shared"

    public static func containerURL(fileManager: FileManager = .default) -> URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    public static func domainPacksRoot(fileManager: FileManager = .default) -> URL? {
        containerURL(fileManager: fileManager)?.appendingPathComponent("DomainPacks", isDirectory: true)
    }

    public static func installedRoot(fileManager: FileManager = .default) -> URL? {
        domainPacksRoot(fileManager: fileManager)?.appendingPathComponent("Installed", isDirectory: true)
    }

    public static func activePacksFile(fileManager: FileManager = .default) -> URL? {
        domainPacksRoot(fileManager: fileManager)?.appendingPathComponent("activePacks.json", isDirectory: false)
    }

    public static func handshakeFile(fileManager: FileManager = .default) -> URL? {
        domainPacksRoot(fileManager: fileManager)?.appendingPathComponent("keyboardHandshake.json", isDirectory: false)
    }
}
