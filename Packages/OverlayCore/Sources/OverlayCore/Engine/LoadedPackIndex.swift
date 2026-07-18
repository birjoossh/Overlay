import Foundation

/// Wraps the exact-match and fuzzy indices for a single pack, built lazily
/// once when a pack becomes active and cached for the process's lifetime.
public struct LoadedPackIndex {
    public let manifest: DomainPackManifest
    private let exactIndex: ExactVariantIndex
    private let fuzzyIndex: SymSpellIndex
    private let frequencyByCanonical: [String: Int]

    public init(manifest: DomainPackManifest, wordList: DomainPackWordList) {
        self.manifest = manifest
        self.exactIndex = ExactVariantIndex(entries: wordList.entries)
        self.fuzzyIndex = SymSpellIndex(entries: wordList.entries)
        var freq: [String: Int] = [:]
        for entry in wordList.entries {
            freq[entry.canonical.lowercased()] = entry.frequency
        }
        self.frequencyByCanonical = freq
    }

    public enum LookupResult {
        /// Token is already a canonical word in this pack — no suggestion needed.
        case alreadyCorrect
        /// Token exactly matches a known variant/misspelling — instant correction.
        case exactVariant(canonical: String, frequency: Int)
        /// Token is close (within threshold) to one or more canonical entries.
        case fuzzy([(canonical: String, distance: Int, frequency: Int)])
        /// No match in this pack at all.
        case none
    }

    public func lookup(_ token: String, maxDistance: Int) -> LookupResult {
        guard !token.isEmpty else { return .none }

        if exactIndex.isCanonical(token) {
            return .alreadyCorrect
        }
        if let canonical = exactIndex.canonicalForVariant(token) {
            let frequency = frequencyByCanonical[canonical.lowercased()] ?? 0
            return .exactVariant(canonical: canonical, frequency: frequency)
        }

        let candidates = fuzzyIndex.candidates(for: token, maxDistance: maxDistance)
        if candidates.isEmpty { return .none }
        return .fuzzy(candidates.map { (canonical: $0.entry.canonical, distance: $0.distance, frequency: $0.entry.frequency) })
    }
}
