import Foundation

/// Reads the catalog of domain packs bundled inside an app's resources
/// (main app bundle at `Resources/Packs/<id>/{manifest.json,words.json}`).
public struct BundledPackCatalog {
    private let bundle: Bundle
    private let subdirectory: String

    public init(bundle: Bundle, subdirectory: String = "Packs") {
        self.bundle = bundle
        self.subdirectory = subdirectory
    }

    /// Discovers every pack folder under the resource subdirectory and decodes its manifest.
    public func allManifests() -> [DomainPackManifest] {
        guard let packsRoot = bundle.url(forResource: subdirectory, withExtension: nil) else { return [] }
        let fileManager = FileManager.default
        guard let packDirs = try? fileManager.contentsOfDirectory(
            at: packsRoot, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
        ) else { return [] }

        return packDirs.compactMap { dir -> DomainPackManifest? in
            let manifestURL = dir.appendingPathComponent("manifest.json")
            guard let data = try? Data(contentsOf: manifestURL) else { return nil }
            return try? JSONDecoder().decode(DomainPackManifest.self, from: data)
        }.sorted { $0.displayName < $1.displayName }
    }

    public func manifest(forPackID id: String) -> DomainPackManifest? {
        allManifests().first { $0.id == id }
    }

    public func wordListURL(forPackID id: String) -> URL? {
        bundle.url(forResource: subdirectory, withExtension: nil)?
            .appendingPathComponent(id)
            .appendingPathComponent("words.json")
    }

    public func manifestURL(forPackID id: String) -> URL? {
        bundle.url(forResource: subdirectory, withExtension: nil)?
            .appendingPathComponent(id)
            .appendingPathComponent("manifest.json")
    }
}
