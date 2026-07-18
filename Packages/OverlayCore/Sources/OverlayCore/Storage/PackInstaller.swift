import Foundation

public enum PackInstallerError: Error, Equatable {
    case containerUnavailable
    case sourceFilesMissing
}

/// Installs (activates) and deletes (deactivates) domain packs into a shared
/// "DomainPacks" root directory. A pack's folder existing under `Installed/`
/// *is* its active state — there is no separate enabled/disabled flag.
///
/// `domainPacksRoot` is injectable so tests can point this at a temp directory
/// standing in for the real App Group container.
public struct PackInstaller {
    private let domainPacksRoot: URL
    private let fileManager: FileManager

    public init(domainPacksRoot: URL, fileManager: FileManager = .default) {
        self.domainPacksRoot = domainPacksRoot
        self.fileManager = fileManager
    }

    /// Convenience initializer pointed at the real App Group shared container.
    public init?(fileManager: FileManager = .default) {
        guard let root = AppGroupConstants.domainPacksRoot(fileManager: fileManager) else { return nil }
        self.init(domainPacksRoot: root, fileManager: fileManager)
    }

    private var installedRoot: URL { domainPacksRoot.appendingPathComponent("Installed", isDirectory: true) }
    private var activePacksFile: URL { domainPacksRoot.appendingPathComponent("activePacks.json", isDirectory: false) }

    public func activePackIDs() -> [String] {
        guard let data = try? Data(contentsOf: activePacksFile),
              let ids = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return ids
    }

    public func isInstalled(_ packID: String) -> Bool {
        var isDirectory: ObjCBool = false
        let exists = fileManager.fileExists(
            atPath: installedRoot.appendingPathComponent(packID).path, isDirectory: &isDirectory
        )
        return exists && isDirectory.boolValue
    }

    /// Copies the pack's manifest.json and words.json from `manifestURL`/`wordListURL`
    /// into `Installed/<id>/` and appends the pack id to the active list.
    @discardableResult
    public func install(packID: String, manifestURL: URL, wordListURL: URL) throws -> Bool {
        guard fileManager.fileExists(atPath: manifestURL.path),
              fileManager.fileExists(atPath: wordListURL.path) else {
            throw PackInstallerError.sourceFilesMissing
        }

        let destDir = installedRoot.appendingPathComponent(packID, isDirectory: true)
        try fileManager.createDirectory(at: destDir, withIntermediateDirectories: true)

        for (source, name) in [(manifestURL, "manifest.json"), (wordListURL, "words.json")] {
            let dest = destDir.appendingPathComponent(name)
            if fileManager.fileExists(atPath: dest.path) {
                try fileManager.removeItem(at: dest)
            }
            try fileManager.copyItem(at: source, to: dest)
        }

        var ids = activePackIDs()
        if !ids.contains(packID) {
            ids.append(packID)
            try writeActiveIDs(ids)
        }
        return true
    }

    @discardableResult
    public func delete(packID: String) throws -> Bool {
        let dir = installedRoot.appendingPathComponent(packID, isDirectory: true)
        if fileManager.fileExists(atPath: dir.path) {
            try fileManager.removeItem(at: dir)
        }
        var ids = activePackIDs()
        if let idx = ids.firstIndex(of: packID) {
            ids.remove(at: idx)
            try writeActiveIDs(ids)
        }
        return true
    }

    public func installedManifest(packID: String) -> DomainPackManifest? {
        let url = installedRoot.appendingPathComponent(packID).appendingPathComponent("manifest.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(DomainPackManifest.self, from: data)
    }

    public func installedWordList(packID: String) -> DomainPackWordList? {
        let url = installedRoot.appendingPathComponent(packID).appendingPathComponent("words.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(DomainPackWordList.self, from: data)
    }

    private func writeActiveIDs(_ ids: [String]) throws {
        try fileManager.createDirectory(at: domainPacksRoot, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(ids)
        try data.write(to: activePacksFile, options: .atomic)
    }
}
