import UIKit
import OverlayCore

/// Baseline suggestions from the system's own spell-check dictionary via
/// UITextChecker — corrections for misspelled tokens plus word completions —
/// so the strip behaves like stock QuickType when no pack has anything to say.
/// System suggestions carry no source pack, which the chip renders untagged.
struct SystemSuggestionProvider {
    private let checker = UITextChecker()

    /// Stock-like predictions for when there is no in-progress token (fresh
    /// field, or right after a space) so the strip is never blank — mirroring
    /// the stock keyboard's QuickType bar at sentence starts.
    func starterPredictions(language: String) -> [TaggedSuggestion] {
        guard language.lowercased().hasPrefix("en") else { return [] }
        return ["I", "The", "I'm"].map {
            TaggedSuggestion(
                word: $0,
                sourcePackIDs: [],
                sourcePackDisplayNames: [],
                editDistance: 0,
                frequency: 0
            )
        }
    }

    func suggestions(for token: String, language: String, limit: Int = 3) -> [TaggedSuggestion] {
        guard token.count >= 2 else { return [] }
        let range = NSRange(location: 0, length: (token as NSString).length)

        var candidates: [String] = []
        let misspelled = checker.rangeOfMisspelledWord(
            in: token, range: range, startingAt: 0, wrap: false, language: language
        )
        if misspelled.location != NSNotFound {
            candidates += checker.guesses(forWordRange: range, in: token, language: language) ?? []
        }
        candidates += checker.completions(forPartialWordRange: range, in: token, language: language) ?? []

        var seen = Set<String>()
        var results: [TaggedSuggestion] = []
        for word in candidates {
            let key = word.lowercased()
            // Skip the token itself and multi-word guesses (the engine and
            // tap-to-replace are single-token).
            guard key != token.lowercased(), !word.contains(" "), seen.insert(key).inserted else { continue }
            results.append(TaggedSuggestion(
                word: word,
                sourcePackIDs: [],
                sourcePackDisplayNames: [],
                editDistance: 0,
                frequency: 0
            ))
            if results.count >= limit { break }
        }
        return results
    }
}
