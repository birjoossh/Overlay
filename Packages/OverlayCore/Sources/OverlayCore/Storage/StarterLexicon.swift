import Foundation

/// Per-language counts of the words the user actually starts sentences with,
/// so starter predictions personalize over time the way stock QuickType does.
/// Stored as a small JSON file in a caller-provided directory (the keyboard
/// extension's own container — no Full Access needed), injectable for tests.
public struct StarterLexicon {
    public static let maxWordsPerLanguage = 200

    private let fileURL: URL
    private let fileManager: FileManager

    public init(directory: URL, fileManager: FileManager = .default) {
        self.fileURL = directory.appendingPathComponent("starterLexicon.json")
        self.fileManager = fileManager
    }

    /// Whether the position after `context` starts a new sentence: an empty
    /// field, or a sentence terminator (with optional closing quote/bracket)
    /// followed only by whitespace.
    public static func isSentenceStart(afterContext context: String) -> Bool {
        var rest = Substring(context)
        while let last = rest.last, last.isWhitespace || last.isNewline {
            if last.isNewline { return true }
            rest = rest.dropLast()
        }
        while let last = rest.last, "\"')]}»”’".contains(last) {
            rest = rest.dropLast()
        }
        guard let last = rest.last else { return true }
        return ".!?।".contains(last)
    }

    /// Record that `word` began a sentence, bumping its count for `language`
    /// (a bare code like "en"). Words are stored with an initial capital, as
    /// starter chips are always shown capitalized.
    public func recordSentenceStart(word: String, language: String) {
        let clean = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let key = clean.prefix(1).uppercased() + clean.dropFirst()

        var all = load()
        var counts = all[language] ?? [:]
        counts[key, default: 0] += 1
        if counts.count > Self.maxWordsPerLanguage {
            // Drop the least-used entries to keep the file bounded.
            let keep = counts.sorted { $0.value > $1.value }.prefix(Self.maxWordsPerLanguage)
            counts = Dictionary(uniqueKeysWithValues: Array(keep))
        }
        all[language] = counts
        save(all)
    }

    /// The most-used sentence starters for `language`, most frequent first;
    /// ties break alphabetically for stable ordering.
    public func topStarters(language: String, limit: Int) -> [String] {
        let counts = load()[language] ?? [:]
        return counts
            .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .prefix(limit)
            .map(\.key)
    }

    // MARK: - Persistence

    private func load() -> [String: [String: Int]] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? JSONDecoder().decode([String: [String: Int]].self, from: data)) ?? [:]
    }

    private func save(_ all: [String: [String: Int]]) {
        try? fileManager.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard let data = try? JSONEncoder().encode(all) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
