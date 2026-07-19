import UIKit
import OverlayCore

/// Baseline suggestions from the system's own spell-check dictionary via
/// UITextChecker — corrections for misspelled tokens plus word completions —
/// so the strip behaves like stock QuickType when no pack has anything to say.
/// System suggestions carry no source pack, which the chip renders untagged.
struct SystemSuggestionProvider {
    private let checker = UITextChecker()

    /// Cold-start seeds per language code. Stock's own predictions come from
    /// a private on-device language model with no public API; these mirror
    /// its well-known sentence starters and only matter until the user's own
    /// starters (learned via `StarterLexicon`) take over.
    private static let seedStarters: [String: [String]] = [
        "en": ["I", "The", "I'm"],
        "es": ["Yo", "No", "Hola"],
        "fr": ["Je", "Le", "Bonjour"],
        "de": ["Ich", "Das", "Hallo"],
        "pt": ["Eu", "Sim", "Olá"],
        "it": ["Io", "Sì", "Ciao"],
        "hi": ["Main", "Haan", "Kya"],
    ]

    /// Stock-like predictions for when there is no in-progress token (fresh
    /// field, or right after a space) so the strip is never blank — mirroring
    /// the stock keyboard's QuickType bar at sentence starts. `language` is
    /// the system default language; the user's own most-used sentence
    /// starters rank first, seeds fill the remaining slots.
    func starterPredictions(language: String, learned: [String]) -> [TaggedSuggestion] {
        let code = Self.languageCode(from: language)
        var words = learned
        for seed in Self.seedStarters[code] ?? [] where words.count < 3 {
            if !words.contains(where: { $0.caseInsensitiveCompare(seed) == .orderedSame }) {
                words.append(seed)
            }
        }
        return words.prefix(3).map {
            TaggedSuggestion(
                word: $0,
                sourcePackIDs: [],
                sourcePackDisplayNames: [],
                editDistance: 0,
                frequency: 0
            )
        }
    }

    /// "en-GB" / "en_GB" / "en" → "en".
    static func languageCode(from language: String) -> String {
        language
            .split(whereSeparator: { $0 == "-" || $0 == "_" })
            .first.map { $0.lowercased() } ?? language.lowercased()
    }

    /// Add a word the user typed or accepted to the system spell-check
    /// dictionary, so future corrections and completions include it — the
    /// same learning the stock keyboard does. Only unknown words are learned;
    /// short fragments are skipped to keep typos out of the dictionary.
    func learn(word: String, language: String) {
        guard word.count >= 3, !UITextChecker.hasLearnedWord(word) else { return }
        let range = NSRange(location: 0, length: (word as NSString).length)
        let misspelled = checker.rangeOfMisspelledWord(
            in: word, range: range, startingAt: 0, wrap: false, language: language
        )
        guard misspelled.location != NSNotFound else { return }
        UITextChecker.learnWord(word)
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
