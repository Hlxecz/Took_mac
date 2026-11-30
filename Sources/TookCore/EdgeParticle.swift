import Foundation

public struct EdgeParticle: Sendable {
    public let x: Double
    public let y: Double
    public let radius: Double
    public let opacity: Double

    public init(index: Int, time: TimeInterval, width: Double, height: Double) {
        let phase = Double(index / 2) / 6 + Double(index % 2) * 0.07 + time / (70 + Double(index % 3) * 9)
        let progress = phase - floor(phase)
        let edge = 8 + sin(time / 4 + Double(index) * 1.9) * 2.5
        x = index.isMultiple(of: 2) ? edge : width - edge
        y = height * (1 - progress)
        radius = 0.9 + Double(index % 3) * 0.3
        let fade = min(1, min(progress, 1 - progress) / 0.05)
        opacity = (0.18 + Double(index % 3) * 0.035) * fade
    }
}
