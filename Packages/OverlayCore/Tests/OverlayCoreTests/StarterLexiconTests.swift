import XCTest
@testable import OverlayCore

final class StarterLexiconTests: XCTestCase {
    private var tempDir: URL!
    private var lexicon: StarterLexicon!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        lexicon = StarterLexicon(directory: tempDir)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    func testRecordsAndRanksByFrequency() {
        lexicon.recordSentenceStart(word: "The", language: "en")
        lexicon.recordSentenceStart(word: "Main", language: "en")
        lexicon.recordSentenceStart(word: "Main", language: "en")

        XCTAssertEqual(lexicon.topStarters(language: "en", limit: 3), ["Main", "The"])
    }

    func testCapitalizesStoredWordsAndMergesCases() {
        lexicon.recordSentenceStart(word: "the", language: "en")
        lexicon.recordSentenceStart(word: "the", language: "en")

        XCTAssertEqual(lexicon.topStarters(language: "en", limit: 1), ["The"])
    }

    func testLanguagesAreIsolated() {
        lexicon.recordSentenceStart(word: "The", language: "en")
        lexicon.recordSentenceStart(word: "Yo", language: "es")

        XCTAssertEqual(lexicon.topStarters(language: "es", limit: 3), ["Yo"])
        XCTAssertEqual(lexicon.topStarters(language: "en", limit: 3), ["The"])
    }

    func testPersistsAcrossInstances() {
        lexicon.recordSentenceStart(word: "Kaise", language: "en")

        let reloaded = StarterLexicon(directory: tempDir)
        XCTAssertEqual(reloaded.topStarters(language: "en", limit: 1), ["Kaise"])
    }

    func testTiesBreakAlphabetically() {
        lexicon.recordSentenceStart(word: "Zebra", language: "en")
        lexicon.recordSentenceStart(word: "Apple", language: "en")

        XCTAssertEqual(lexicon.topStarters(language: "en", limit: 2), ["Apple", "Zebra"])
    }

    func testCapsTrackedWordsPerLanguage() {
        for i in 0..<(StarterLexicon.maxWordsPerLanguage + 50) {
            lexicon.recordSentenceStart(word: "Word\(i)", language: "en")
        }
        // The frequent word must survive the cap.
        for _ in 0..<5 {
            lexicon.recordSentenceStart(word: "Keeper", language: "en")
        }

        XCTAssertEqual(lexicon.topStarters(language: "en", limit: 1), ["Keeper"])
    }

    func testIgnoresEmptyWords() {
        lexicon.recordSentenceStart(word: "   ", language: "en")
        XCTAssertTrue(lexicon.topStarters(language: "en", limit: 3).isEmpty)
    }

    // MARK: - Sentence-start detection

    func testSentenceStartDetection() {
        XCTAssertTrue(StarterLexicon.isSentenceStart(afterContext: ""))
        XCTAssertTrue(StarterLexicon.isSentenceStart(afterContext: "Hello. "))
        XCTAssertTrue(StarterLexicon.isSentenceStart(afterContext: "Really?! "))
        XCTAssertTrue(StarterLexicon.isSentenceStart(afterContext: "Line one\n"))
        XCTAssertTrue(StarterLexicon.isSentenceStart(afterContext: "He said \"stop.\" "))
        XCTAssertTrue(StarterLexicon.isSentenceStart(afterContext: "ठीक है। "))

        XCTAssertFalse(StarterLexicon.isSentenceStart(afterContext: "Hello "))
        XCTAssertFalse(StarterLexicon.isSentenceStart(afterContext: "Hello, "))
        XCTAssertFalse(StarterLexicon.isSentenceStart(afterContext: "one two "))
    }
}
