import XCTest
@testable import OverlayCore

final class EditDistanceTests: XCTestCase {
    func testIdenticalStringsHaveZeroDistance() {
        XCTAssertEqual(EditDistance.bounded("kaise", "kaise", maxDistance: 2), 0)
    }

    func testSingleSubstitution() {
        XCTAssertEqual(EditDistance.bounded("cat", "bat", maxDistance: 2), 1)
    }

    func testSingleDeletion() {
        XCTAssertEqual(EditDistance.bounded("kse", "kaise", maxDistance: 2), 2)
    }

    func testAdjacentTransposition() {
        XCTAssertEqual(EditDistance.bounded("kasie", "kaise", maxDistance: 2), 1)
    }

    func testDistanceBeyondBoundReturnsNil() {
        XCTAssertNil(EditDistance.bounded("hello", "goodbye", maxDistance: 2))
    }

    func testEmptyStringAgainstNonEmpty() {
        XCTAssertEqual(EditDistance.bounded("", "hi", maxDistance: 2), 2)
        XCTAssertNil(EditDistance.bounded("", "hello", maxDistance: 2))
    }

    func testThresholdScalesWithTokenLength() {
        XCTAssertEqual(EditDistance.maxDistanceThreshold(forTokenLength: 3), 1)
        XCTAssertEqual(EditDistance.maxDistanceThreshold(forTokenLength: 4), 1)
        XCTAssertEqual(EditDistance.maxDistanceThreshold(forTokenLength: 5), 2)
        XCTAssertEqual(EditDistance.maxDistanceThreshold(forTokenLength: 10), 2)
    }
}
