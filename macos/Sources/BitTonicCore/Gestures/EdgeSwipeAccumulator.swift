import Foundation

public final class EdgeSwipeAccumulator {
    public let deadzone: Double
    public let maxPalmMajorAxis: Double

    private let classifier = GestureZoneClassifier()
    private var trackedContactId: Int?
    private var trackedSide: EdgeSide?
    private var lastY: Double = 0
    private var pendingDelta: Double = 0

    public init(deadzone: Double = 0.012, maxPalmMajorAxis: Double = 14.0) {
        self.deadzone = deadzone
        self.maxPalmMajorAxis = maxPalmMajorAxis
    }

    public func process(frame: TouchFrame, config: TrackpadConfig) -> [RecognizedGesture] {
        var events: [RecognizedGesture] = []

        // Require a single deliberate finger contact to avoid interfering with multi-finger gestures.
        let activeContacts = frame.contacts.filter { $0.phase == .began || $0.phase == .moved }
        if activeContacts.count > 1 {
            reset()
            return events
        }

        for contact in frame.contacts {
            // Palm rejection heuristic based on contact major axis.
            if contact.majorAxis > maxPalmMajorAxis {
                if trackedContactId == contact.id {
                    reset()
                }
                continue
            }

            switch contact.phase {
            case .began:
                if let side = classifier.edgeSide(for: contact.normalizedX, edgeZoneWidth: config.edgeZoneWidth) {
                    trackedContactId = contact.id
                    trackedSide = side
                    lastY = contact.normalizedY
                    pendingDelta = 0
                } else {
                    reset()
                }

            case .moved:
                if trackedContactId == nil,
                   let side = classifier.edgeSide(for: contact.normalizedX, edgeZoneWidth: config.edgeZoneWidth) {
                    trackedContactId = contact.id
                    trackedSide = side
                    lastY = contact.normalizedY
                    pendingDelta = 0
                    continue
                }

                guard contact.id == trackedContactId, let side = trackedSide else {
                    continue
                }

                // Cancel if finger drifts far outside its edge strip.
                guard classifier.edgeSide(for: contact.normalizedX, edgeZoneWidth: config.edgeZoneWidth) == side else {
                    reset()
                    continue
                }

                let rawDeltaY = contact.normalizedY - lastY
                lastY = contact.normalizedY
                pendingDelta += rawDeltaY

                if abs(pendingDelta) >= deadzone {
                    let directionMultiplier = config.invertSwipeDirection ? -1.0 : 1.0
                    let sensitivity = min(
                        max(config.swipeSensitivity, TrackpadConfig.swipeSensitivityRange.lowerBound),
                        TrackpadConfig.swipeSensitivityRange.upperBound
                    )
                    let adjusted = pendingDelta * sensitivity * directionMultiplier
                    pendingDelta = 0
                    events.append(.edgeSwipe(side: side, normalizedDeltaY: adjusted))
                }

            case .ended, .cancelled:
                if contact.id == trackedContactId {
                    reset()
                }
            }
        }

        return events
    }

    public func reset() {
        trackedContactId = nil
        trackedSide = nil
        lastY = 0
        pendingDelta = 0
    }
}
