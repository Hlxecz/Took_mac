import XCTest
@testable import TookCore

final class EdgeParticleTests: XCTestCase {
    func testParticlesMoveVisiblyWithinTwoSeconds() {
        for index in 0..<12 {
            let first = EdgeParticle(index: index, time: 100, width: 480, height: 650)
            let next = EdgeParticle(index: index, time: 102, width: 480, height: 650)
            let distance = abs(first.y - next.y)
            let travel = min(distance, 650 - distance)
            XCTAssertGreaterThan(travel, 12)
            XCTAssertLessThan(travel, 20)
        }
    }

    func testParticlesStayOutsideTextAndCardsAcrossSizesAndTimes() {
        for width in [400.0, 480, 1200] {
            for time in [0.0, 0.1, 70, 1000, 817_000_000] {
                for index in 0..<12 {
                    let dot = EdgeParticle(index: index, time: time, width: width, height: 650)
                    XCTAssertTrue(dot.x + dot.radius < 20 || dot.x - dot.radius > width - 20)
                    XCTAssertTrue((0...650).contains(dot.y))
                    XCTAssertTrue((0...0.25).contains(dot.opacity))
                }
            }
        }
    }

    func testLoopBoundaryFadesInsteadOfShowingATeleport() {
        let before = EdgeParticle(index: 0, time: 69.99, width: 480, height: 650)
        let after = EdgeParticle(index: 0, time: 70.01, width: 480, height: 650)
        XCTAssertLessThan(before.opacity, 0.01)
        XCTAssertLessThan(after.opacity, 0.01)
    }
}
