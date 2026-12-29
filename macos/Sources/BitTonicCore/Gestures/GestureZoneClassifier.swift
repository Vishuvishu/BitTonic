import Foundation

public struct GestureZoneClassifier {
    public init() {}

    public func classify(normalizedX: Double, edgeZoneWidth: Double) -> TrackpadZone {
        let clampedX = min(max(normalizedX, 0.0), 1.0)
        let width = min(
            max(edgeZoneWidth, TrackpadConfig.edgeZoneWidthRange.lowerBound),
            TrackpadConfig.edgeZoneWidthRange.upperBound
        )

        if clampedX <= width {
            return .left
        }
        if clampedX >= (1.0 - width) {
            return .right
        }
        return .center
    }

    public func edgeSide(for normalizedX: Double, edgeZoneWidth: Double) -> EdgeSide? {
        switch classify(normalizedX: normalizedX, edgeZoneWidth: edgeZoneWidth) {
        case .left:
            return .left
        case .right:
            return .right
        case .center:
            return nil
        }
    }
}
