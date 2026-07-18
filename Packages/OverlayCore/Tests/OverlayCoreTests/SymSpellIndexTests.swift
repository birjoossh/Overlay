import XCTest
@testable import OverlayCore

final class SymSpellIndexTests: XCTestCase {
    private func makeIndex() -> SymSpellIndex {
        SymSpellIndex(entries: [
            CanonicalEntry(canonical: "kaise", variants: ["kaisay", "kese"], frequency: 950),
            CanonicalEntry(canonical: "accha", variants: ["acha", "achha"], frequency: 800)
        ])
    }

    func testCandidateWithinThresholdIsReturned() {
        let index = makeIndex()
        let results = index.candidates(for: "kse", maxDistance: 2)
        // Matches via the "kese" variant (distance 1 from "kse"), closer than the canonical itself.
        XCTAssertTrue(results.contains { $0.entry.canonical == "kaise" && $0.distance == 1 })
    }

    func testCandidateBeyondThresholdIsExcluded() {
        let index = makeIndex()
        let results = index.candidates(for: "zzzzzzzz", maxDistance: 1)
        XCTAssertFalse(results.contains { $0.entry.canonical == "kaise" })
    }

    func testResultsAreSortedByDistanceThenFrequency() {
        let index = SymSpellIndex(entries: [
            CanonicalEntry(canonical: "aaaa", variants: [], frequency: 10),
            CanonicalEntry(canonical: "aaab", variants: [], frequency: 999)
        ])
        let results = index.candidates(for: "aaac", maxDistance: 1)
        // Both are distance 1 from "aaac"; higher-frequency one should sort first.
        XCTAssertEqual(results.first?.entry.canonical, "aaab")
    }
}
