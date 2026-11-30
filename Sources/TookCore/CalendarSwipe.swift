import Foundation

public struct CalendarSwipe: Sendable {
    private var accumulated: Double = 0
    private var lastTime: TimeInterval = -.infinity
    private var moved = false
    public init() {}

    public mutating func consume(horizontal: Double, vertical: Double, time: TimeInterval,
                                 newGesture: Bool, momentum: Bool, hasPhase: Bool = false) -> Int? {
        if newGesture || (!hasPhase && time - lastTime > 0.35) {
            accumulated = 0
            moved = false
        }
        lastTime = time
        guard !momentum, abs(horizontal) > abs(vertical) * 1.4, horizontal != 0, !moved else { return nil }
        accumulated += horizontal
        guard abs(accumulated) >= 45 else { return nil }
        moved = true
        return accumulated > 0 ? -1 : 1
    }
}
