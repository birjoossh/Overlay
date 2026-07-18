import XCTest
@testable import OverlayCore

final class SuggestionEngineTests: XCTestCase {
    private func pack(id: String, name: String, entries: [CanonicalEntry]) -> LoadedPackIndex {
        LoadedPackIndex(
            manifest: DomainPackManifest(
                id: id, displayName: name, description: "", category: "dialect",
                domainTag: "test", version: "1.0", wordCount: entries.count, iconSystemName: "text.bubble"
            ),
            wordList: DomainPackWordList(entries: entries)
        )
    }

    func testExactCanonicalMatchProducesNoSuggestion() {
        let hinglish = pack(id: "hinglish-core", name: "Hinglish Core", entries: [
            CanonicalEntry(canonical: "kaise", variants: ["kse"], frequency: 950)
        ])
        let results = SuggestionEngine().suggestions(for: "kaise", activePacks: [hinglish])
        XCTAssertTrue(results.isEmpty)
    }

    func testExactVariantMatchProducesInstantCorrection() {
        let hinglish = pack(id: "hinglish-core", name: "Hinglish Core", entries: [
            CanonicalEntry(canonical: "kaise", variants: ["kse"], frequency: 950)
        ])
        let results = SuggestionEngine().suggestions(for: "kse", activePacks: [hinglish])
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.word, "kaise")
        XCTAssertEqual(results.first?.editDistance, 0)
        XCTAssertEqual(results.first?.sourcePackIDs, ["hinglish-core"])
    }

    func testSinglePackFuzzyMatch() {
        let medical = pack(id: "medical-general", name: "Medical — General", entries: [
            CanonicalEntry(canonical: "hypertension", variants: [], frequency: 500)
        ])
        let results = SuggestionEngine().suggestions(for: "hypertention", activePacks: [medical])
        XCTAssertEqual(results.first?.word, "hypertension")
        XCTAssertEqual(results.first?.sourcePackDisplayNames, ["Medical — General"])
    }

    func testTwoPacksAgreeMergeIntoOneTaggedSuggestion() {
        let packA = pack(id: "pack-a", name: "Pack A", entries: [
            CanonicalEntry(canonical: "hello", variants: ["helo"], frequency: 100)
        ])
        let packB = pack(id: "pack-b", name: "Pack B", entries: [
            CanonicalEntry(canonical: "hello", variants: ["helo"], frequency: 200)
        ])
        let results = SuggestionEngine().suggestions(for: "helo", activePacks: [packA, packB])
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(Set(results.first?.sourcePackIDs ?? []), Set(["pack-a", "pack-b"]))
    }

    func testTwoPacksDisagreeProduceTwoTaggedSuggestions() {
        // Same variant token, different canonical correction per pack -- the
        // literal multi-domain-conflict requirement from the product spec.
        let hinglish = pack(id: "hinglish-core", name: "Hinglish Core", entries: [
            CanonicalEntry(canonical: "hinglish-canonical", variants: ["conflictword"], frequency: 100)
        ])
        let medical = pack(id: "medical-general", name: "Medical — General", entries: [
            CanonicalEntry(canonical: "medical-canonical", variants: ["conflictword"], frequency: 100)
        ])
        let results = SuggestionEngine().suggestions(for: "conflictword", activePacks: [hinglish, medical])
        XCTAssertEqual(results.count, 2)
        let words = Set(results.map { $0.word })
        XCTAssertEqual(words, Set(["hinglish-canonical", "medical-canonical"]))
        for suggestion in results {
            XCTAssertEqual(suggestion.sourcePackIDs.count, 1)
        }
    }

    func testZeroActivePacksReturnsEmpty() {
        XCTAssertTrue(SuggestionEngine().suggestions(for: "kse", activePacks: []).isEmpty)
    }

    func testVeryShortTokenSuppressedByThreshold() {
        let hinglish = pack(id: "hinglish-core", name: "Hinglish Core", entries: [
            CanonicalEntry(canonical: "hi", variants: [], frequency: 100)
        ])
        // "xy" is distance 2 from "hi" but threshold for a 2-char token is 1.
        let results = SuggestionEngine().suggestions(for: "xy", activePacks: [hinglish])
        XCTAssertTrue(results.isEmpty)
    }
}
