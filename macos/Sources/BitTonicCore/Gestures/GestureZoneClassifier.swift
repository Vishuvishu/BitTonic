import Foundation

public struct GestureZoneClassifier {
    public init() {}

    public func classify(normalizedX: Double, edgeZoneWidth: Double) -> TrackpadZone {
        let clampedX = min(max(normalizedX, 0.0), 1.0)
        let width = min(
            max(edgeZoneWidth, TrackpadConfig.edgeZoneWidthRange.lowerBound),
            TrackpadConfig.edgeZoneWidthRange.upperBound
        )

        let epsilon = 1e-9
        if clampedX <= width + epsilon {
            return .left
        }
        if clampedX >= (1.0 - width) - epsilon {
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
        case .top, .bottom, .center:
            return nil
        }
    }

    public func classify(normalizedX: Double, normalizedY: Double, edgeZoneWidth: Double) -> TrackpadZone {
        let xZone = classify(normalizedX: normalizedX, edgeZoneWidth: edgeZoneWidth)
        if xZone != .center {
            return xZone
        }
        if let hEdge = horizontalEdge(for: normalizedY, edgeZoneWidth: edgeZoneWidth) {
            return hEdge == .top ? .top : .bottom
        }
        return .center
    }

    public func horizontalEdge(for normalizedY: Double, edgeZoneWidth: Double) -> HorizontalEdge? {
        let clampedY = min(max(normalizedY, 0.0), 1.0)
        let width = min(
            max(edgeZoneWidth, TrackpadConfig.edgeZoneWidthRange.lowerBound),
            TrackpadConfig.edgeZoneWidthRange.upperBound
        )
        let epsilon = 1e-9
        if clampedY >= (1.0 - width) - epsilon {
            return .top
        }
        if clampedY <= width + epsilon {
            return .bottom
        }
        return nil
    }
}
