import Foundation
import OverlayCore

@MainActor
final class PackCatalogViewModel: ObservableObject {
    struct Row: Identifiable {
        let manifest: DomainPackManifest
        var isInstalled: Bool
        var id: String { manifest.id }
    }

    @Published private(set) var rows: [Row] = []
    @Published var searchText: String = ""
    @Published private(set) var containerUnavailable = false

    private let catalog: BundledPackCatalog
    private let installer: PackInstaller?

    init(bundle: Bundle = .main) {
        catalog = BundledPackCatalog(bundle: bundle)
        installer = PackInstaller()
        containerUnavailable = installer == nil
        reload()
    }

    var filteredRows: [Row] {
        guard !searchText.isEmpty else { return rows }
        let query = searchText.lowercased()
        return rows.filter {
            $0.manifest.displayName.lowercased().contains(query)
                || $0.manifest.description.lowercased().contains(query)
                || $0.manifest.domainTag.lowercased().contains(query)
        }
    }

    func reload() {
        guard let installer else {
            rows = catalog.allManifests().map { Row(manifest: $0, isInstalled: false) }
            return
        }
        rows = catalog.allManifests().map { manifest in
            Row(manifest: manifest, isInstalled: installer.isInstalled(manifest.id))
        }
    }

    func install(_ manifest: DomainPackManifest) {
        guard let installer,
              let manifestURL = catalog.manifestURL(forPackID: manifest.id),
              let wordListURL = catalog.wordListURL(forPackID: manifest.id) else { return }
        try? installer.install(packID: manifest.id, manifestURL: manifestURL, wordListURL: wordListURL)
        reload()
    }

    func delete(_ manifest: DomainPackManifest) {
        guard let installer else { return }
        try? installer.delete(packID: manifest.id)
        reload()
    }
}
