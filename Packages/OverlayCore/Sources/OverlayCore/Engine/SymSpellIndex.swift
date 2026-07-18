import Foundation

/// SymSpell-style precomputed-deletions fuzzy index: gives O(1)-average
/// candidate lookup instead of comparing the typed token against every
/// dictionary entry. Candidates are then verified with true bounded
/// Damerau-Levenshtein distance before being trusted.
public struct SymSpellIndex {
    public static let defaultMaxDeletions = 2
    /// Standard SymSpell prefix optimization: deletes are generated only from
    /// the first `prefixLength` characters, which bounds index size for long
    /// words (medical terms) without affecting correctness — two strings
    /// within edit distance N still share a delete key of their prefixes.
    public static let defaultPrefixLength = 7

    private let entries: [CanonicalEntry]
    /// deleteKey -> indices into `entries` whose canonical or a variant produced that deleteKey.
    private let deleteMap: [String: [Int]]
    private let maxDeletions: Int
    private let prefixLength: Int

    public init(
        entries: [CanonicalEntry],
        maxDeletions: Int = SymSpellIndex.defaultMaxDeletions,
        prefixLength: Int = SymSpellIndex.defaultPrefixLength
    ) {
        self.entries = entries
        self.maxDeletions = maxDeletions
        self.prefixLength = prefixLength
        var map: [String: [Int]] = [:]
        for (index, entry) in entries.enumerated() {
            var strings = entry.variants
            strings.append(entry.canonical)
            var seenKeys = Set<String>()
            for string in strings {
                let prefix = String(string.lowercased().prefix(prefixLength))
                for key in Self.deletes(of: prefix, upTo: maxDeletions) {
                    if seenKeys.insert(key).inserted {
                        map[key, default: []].append(index)
                    }
                }
            }
        }
        self.deleteMap = map
    }

    /// Returns candidate entries whose canonical or variant strings are within
    /// `maxDistance` of `token`, verified by true edit distance, ascending by
    /// distance then descending by frequency.
    public func candidates(for token: String, maxDistance: Int) -> [(entry: CanonicalEntry, distance: Int)] {
        let lowered = token.lowercased()
        let deletionsToGenerate = min(maxDistance, maxDeletions)

        var candidateIndices = Set<Int>()
        // The index stores deletes of prefixes, so the query must too.
        let queryPrefix = String(lowered.prefix(prefixLength))
        for key in Self.deletes(of: queryPrefix, upTo: deletionsToGenerate) {
            if let indices = deleteMap[key] {
                candidateIndices.formUnion(indices)
            }
        }

        var results: [(CanonicalEntry, Int)] = []
        for index in candidateIndices {
            let entry = entries[index]
            var best = EditDistance.bounded(lowered, entry.canonical.lowercased(), maxDistance: maxDistance)
            for variant in entry.variants {
                if let d = EditDistance.bounded(lowered, variant.lowercased(), maxDistance: maxDistance) {
                    best = min(best ?? d, d)
                }
            }
            if let distance = best {
                results.append((entry, distance))
            }
        }
        return results.sorted {
            if $0.1 != $1.1 { return $0.1 < $1.1 }
            return $0.0.frequency > $1.0.frequency
        }
    }

    private static func deletes(of string: String, upTo maxDeletions: Int) -> Set<String> {
        var results: Set<String> = [string]
        var frontier: Set<String> = [string]
        for _ in 0..<maxDeletions {
            var next: Set<String> = []
            for s in frontier {
                guard s.count > 1 else { continue }
                for i in s.indices {
                    var copy = s
                    copy.remove(at: i)
                    if results.insert(copy).inserted {
                        next.insert(copy)
                    }
                }
            }
            if next.isEmpty { break }
            frontier = next
        }
        return results
    }
}
