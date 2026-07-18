import XCTest
@testable import OverlayCore

/// Smoke checks that the engine stays fast at real pack size (~5000 entries),
/// matching the rebuilt Hinglish/medical packs.
final class ScaleSmokeTests: XCTestCase {
    private static func syntheticEntries(_ count: Int) -> [CanonicalEntry] {
        let syllables = ["ka", "ri", "mo", "ten", "lo", "shi", "pa", "der", "vu", "ne"]
        var entries: [CanonicalEntry] = []
        var i = 0
        while entries.count < count {
            let word = (0..<4).map { syllables[(i + $0 * 3) % syllables.count] }.joined() + String(i)
            entries.append(CanonicalEntry(canonical: word, variants: [String(word.dropLast())], frequency: i))
            i += 1
        }
        return entries
    }

    func testIndexBuildAndLookupAtPackScale() {
        let entries = Self.syntheticEntries(5000)

        let buildStart = Date()
        let index = LoadedPackIndex(
            manifest: DomainPackManifest(
                id: "scale", displayName: "Scale", description: "", category: "test",
                domainTag: "test", version: "1.0", wordCount: entries.count, iconSystemName: "gear"
            ),
            wordList: DomainPackWordList(entries: entries)
        )
        let buildSeconds = Date().timeIntervalSince(buildStart)
        XCTAssertLessThan(buildSeconds, 5.0, "Index build too slow: \(buildSeconds)s")

        let engine = SuggestionEngine()
        let lookupStart = Date()
        for i in stride(from: 0, to: 1000, by: 1) {
            _ = engine.suggestions(for: "karimoten\(i)", activePacks: [index])
        }
        let perLookup = Date().timeIntervalSince(lookupStart) / 1000
        XCTAssertLessThan(perLookup, 0.005, "Lookup too slow: \(perLookup * 1000)ms per keystroke")
    }
}
