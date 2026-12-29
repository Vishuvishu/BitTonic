import Foundation

public final class DoubleTapDetector {
    public let maxTapDuration: TimeInterval
    public let maxInterTapInterval: TimeInterval
    public let maxTravelDistance: Double
    public let maxPalmMajorAxis: Double

    private let classifier = GestureZoneClassifier()

    private struct ActiveTap {
        let id: Int
        let zone: TrackpadZone
        let startTime: TimeInterval
        let startX: Double
        let startY: Double
        var maxDistance: Double = 0
    }

    private struct CompletedTap {
        let zone: TrackpadZone
        let endTime: TimeInterval
    }

    private var activeTap: ActiveTap?
    private var lastCompletedTap: CompletedTap?

    public init(
        maxTapDuration: TimeInterval = 0.20,
        maxInterTapInterval: TimeInterval = 0.28,
        maxTravelDistance: Double = 0.06,
        maxPalmMajorAxis: Double = 14.0
    ) {
        self.maxTapDuration = maxTapDuration
        self.maxInterTapInterval = maxInterTapInterval
        self.maxTravelDistance = maxTravelDistance
        self.maxPalmMajorAxis = maxPalmMajorAxis
    }

    public func process(frame: TouchFrame, config: TrackpadConfig) -> [RecognizedGesture] {
        var events: [RecognizedGesture] = []

        let activeContacts = frame.contacts.filter { $0.phase == .began || $0.phase == .moved }
        if activeContacts.count > 1 {
            activeTap = nil
            lastCompletedTap = nil
            return events
        }

        for contact in frame.contacts {
            if contact.majorAxis > maxPalmMajorAxis {
                activeTap = nil
                lastCompletedTap = nil
                continue
            }

            switch contact.phase {
            case .began:
                let zone = classifier.classify(
                    normalizedX: contact.normalizedX,
                    normalizedY: contact.normalizedY,
                    edgeZoneWidth: config.edgeZoneWidth
                )
                activeTap = ActiveTap(
                    id: contact.id,
                    zone: zone,
                    startTime: frame.timestamp,
                    startX: contact.normalizedX,
                    startY: contact.normalizedY
                )

            case .moved:
                guard var tap = activeTap, tap.id == contact.id else { continue }
                let dx = contact.normalizedX - tap.startX
                let dy = contact.normalizedY - tap.startY
                let dist = sqrt(dx * dx + dy * dy)
                tap.maxDistance = max(tap.maxDistance, dist)
                if tap.maxDistance > maxTravelDistance {
                    activeTap = nil
                } else {
                    activeTap = tap
                }

            case .ended:
                guard let tap = activeTap, tap.id == contact.id else { continue }
                activeTap = nil

                let duration = frame.timestamp - tap.startTime
                guard duration >= 0,
                      duration <= maxTapDuration,
                      tap.maxDistance <= maxTravelDistance else {
                    lastCompletedTap = nil
                    continue
                }

                if let previous = lastCompletedTap,
                   previous.zone == tap.zone,
                   (frame.timestamp - previous.endTime) >= 0,
                   (frame.timestamp - previous.endTime) <= maxInterTapInterval {
                    lastCompletedTap = nil
                    events.append(.doubleTap(zone: tap.zone))
                } else {
                    lastCompletedTap = CompletedTap(zone: tap.zone, endTime: frame.timestamp)
                }

            case .cancelled:
                if activeTap?.id == contact.id {
                    activeTap = nil
                }
                lastCompletedTap = nil
            }
        }

        return events
    }

    public func reset() {
        activeTap = nil
        lastCompletedTap = nil
    }
}
