import XCTest
@testable import OverlayCore

final class TokenizerTests: XCTestCase {
    func testTokenAtStringStart() {
        XCTAssertEqual(Tokenizer.currentToken(fromContextBeforeCursor: "kse"), "kse")
    }

    func testTokenMidSentence() {
        XCTAssertEqual(Tokenizer.currentToken(fromContextBeforeCursor: "hello kse"), "kse")
    }

    func testTokenAfterPunctuation() {
        XCTAssertEqual(Tokenizer.currentToken(fromContextBeforeCursor: "hello, kse"), "kse")
    }

    func testTokenAfterNewline() {
        XCTAssertEqual(Tokenizer.currentToken(fromContextBeforeCursor: "line one\nkse"), "kse")
    }

    func testEmptyContextHasNoToken() {
        XCTAssertNil(Tokenizer.currentToken(fromContextBeforeCursor: ""))
    }

    func testTrailingSpaceHasNoToken() {
        XCTAssertNil(Tokenizer.currentToken(fromContextBeforeCursor: "hello "))
    }

    func testTrailingPunctuationHasNoToken() {
        XCTAssertNil(Tokenizer.currentToken(fromContextBeforeCursor: "hello."))
    }
}
