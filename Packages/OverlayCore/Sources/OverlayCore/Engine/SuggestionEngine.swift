import Foundation

/// Queries every currently-active pack's loaded index for the typed token and
/// merges/tags results: packs that agree on the same corrected word are
/// merged into one suggestion crediting both; packs that disagree produce
/// separate suggestions, each tagged with its own source pack.
public struct SuggestionEngine {
    public init() {}

    public func suggestions(for token: String, activePacks: [LoadedPackIndex]) -> [TaggedSuggestion] {
        guard !token.isEmpty else { return [] }
        let maxDistance = EditDistance.maxDistanceThreshold(forTokenLength: token.count)

        struct PackCandidate {
            let packID: String
            let packDisplayName: String
            let word: String
            let distance: Int
            let frequency: Int
        }

        var perPackBest: [PackCandidate] = []
        for pack in activePacks {
            switch pack.lookup(token, maxDistance: maxDistance) {
            case .alreadyCorrect, .none:
                continue
            case .exactVariant(let canonical, let frequency):
                perPackBest.append(PackCandidate(
                    packID: pack.manifest.id, packDisplayName: pack.manifest.displayName,
                    word: canonical, distance: 0, frequency: frequency
                ))
            case .fuzzy(let candidates):
                if let best = candidates.first {
                    perPackBest.append(PackCandidate(
                        packID: pack.manifest.id, packDisplayName: pack.manifest.displayName,
                        word: best.canonical, distance: best.distance, frequency: best.frequency
                    ))
                }
            }
        }

        // Group candidates that propose the same corrected word (case-insensitive)
        // so agreeing packs merge into one tagged suggestion; first-seen order
        // here tracks pack-activation order since `activePacks` is iterated in order.
        var groups: [String: [PackCandidate]] = [:]
        var groupOrder: [String] = []
        for candidate in perPackBest {
            let key = candidate.word.lowercased()
            if groups[key] == nil { groupOrder.append(key) }
            groups[key, default: []].append(candidate)
        }

        let suggestions: [TaggedSuggestion] = groupOrder.map { key in
            let group = groups[key]!
            return TaggedSuggestion(
                word: group.first!.word,
                sourcePackIDs: group.map { $0.packID },
                sourcePackDisplayNames: group.map { $0.packDisplayName },
                editDistance: group.map { $0.distance }.min() ?? 0,
                frequency: group.map { $0.frequency }.max() ?? 0
            )
        }

        // Stable sort preserves pack-activation order as the final tiebreaker.
        return suggestions.sorted { a, b in
            if a.editDistance != b.editDistance { return a.editDistance < b.editDistance }
            if a.frequency != b.frequency { return a.frequency > b.frequency }
            return false
        }
    }
}
