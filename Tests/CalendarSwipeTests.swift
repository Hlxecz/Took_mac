import XCTest
@testable import TookCore

final class CalendarSwipeTests: XCTestCase {
    func testOneMonthPerGestureAndMomentumDoesNotSkipMonths() {
        var swipe = CalendarSwipe()
        XCTAssertNil(swipe.consume(horizontal: -20, vertical: 0, time: 1, newGesture: true, momentum: false, hasPhase: true))
        XCTAssertEqual(swipe.consume(horizontal: -30, vertical: 0, time: 1.02, newGesture: false, momentum: false), 1)
        XCTAssertNil(swipe.consume(horizontal: -80, vertical: 0, time: 1.05, newGesture: false, momentum: false))
        XCTAssertNil(swipe.consume(horizontal: -80, vertical: 0, time: 1.45, newGesture: false, momentum: false, hasPhase: true))
        XCTAssertNil(swipe.consume(horizontal: -100, vertical: 0, time: 1.5, newGesture: false, momentum: true))
        XCTAssertEqual(swipe.consume(horizontal: 50, vertical: 0, time: 2, newGesture: true, momentum: false), -1)
    }

    func testVerticalScrollDoesNotChangeMonth() {
        var swipe = CalendarSwipe()
        XCTAssertNil(swipe.consume(horizontal: 10, vertical: 50, time: 1, newGesture: true, momentum: false))
        XCTAssertNil(swipe.consume(horizontal: 20, vertical: 40, time: 1.1, newGesture: false, momentum: false))
        XCTAssertEqual(swipe.consume(horizontal: -50, vertical: 1, time: 1.2, newGesture: false, momentum: false), 1)
    }

    func testWheelGesturesResetAfterQuietInterval() {
        var swipe = CalendarSwipe()
        XCTAssertEqual(swipe.consume(horizontal: -50, vertical: 0, time: 1, newGesture: false, momentum: false), 1)
        XCTAssertNil(swipe.consume(horizontal: -50, vertical: 0, time: 1.1, newGesture: false, momentum: false))
        XCTAssertEqual(swipe.consume(horizontal: -50, vertical: 0, time: 1.6, newGesture: false, momentum: false), 1)
    }
}
