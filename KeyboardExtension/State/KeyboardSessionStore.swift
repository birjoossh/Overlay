import Foundation
import OverlayCore

/// Loads and caches active packs' indices for the lifetime of the keyboard
/// extension's process. Diffs against `activePacks.json` once per
/// `viewWillAppear`, lazily indexing newly-active packs and evicting ones
/// that are no longer active, leaving unchanged packs cached.
final class KeyboardSessionStore {
    private var loadedIndices: [String: LoadedPackIndex] = [:]
    private let installer: PackInstaller?

    init(installer: PackInstaller? = PackInstaller()) {
        self.installer = installer
    }

    func refreshActivePacks() {
        guard let installer else { return }
        let activeIDs = Set(installer.activePackIDs())

        for id in loadedIndices.keys where !activeIDs.contains(id) {
            loadedIndices.removeValue(forKey: id)
        }

        for id in activeIDs where loadedIndices[id] == nil {
            guard let manifest = installer.installedManifest(packID: id),
                  let wordList = installer.installedWordList(packID: id) else { continue }
            loadedIndices[id] = LoadedPackIndex(manifest: manifest, wordList: wordList)
        }
    }

    /// Ordered to match pack-activation order, which `SuggestionEngine` uses
    /// as its final tiebreaker.
    var activeIndices: [LoadedPackIndex] {
        guard let installer else { return Array(loadedIndices.values) }
        return installer.activePackIDs().compactMap { loadedIndices[$0] }
    }
}
