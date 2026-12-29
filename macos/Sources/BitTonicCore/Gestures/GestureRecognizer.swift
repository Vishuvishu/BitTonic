import Foundation

public final class GestureRecognizer: GestureRecognizerProtocol {
    private let swipeAccumulator: EdgeSwipeAccumulator
    private let doubleTapDetector: DoubleTapDetector
    private var wasModifierActive = false

    public init(
        swipeAccumulator: EdgeSwipeAccumulator = EdgeSwipeAccumulator(),
        doubleTapDetector: DoubleTapDetector = DoubleTapDetector()
    ) {
        self.swipeAccumulator = swipeAccumulator
        self.doubleTapDetector = doubleTapDetector
    }

    public func process(
        frame: TouchFrame,
        activeModifiers: Set<ModifierKey>,
        config: TrackpadConfig
    ) -> [RecognizedGesture] {
        guard config.enabled else {
            if wasModifierActive {
                reset()
            }
            return []
        }

        let required = Set(config.modifierChord)
        let isModifierMatch = !required.isEmpty && activeModifiers == required

        guard isModifierMatch else {
            if wasModifierActive {
                reset()
            }
            return []
        }

        wasModifierActive = true

        var results: [RecognizedGesture] = []
        results.append(contentsOf: swipeAccumulator.process(frame: frame, config: config))
        results.append(contentsOf: doubleTapDetector.process(frame: frame, config: config))

        // Filter against enabled rules in config.
        return results.filter { gesture in
            let trigger: GestureTrigger
            switch gesture {
            case .edgeSwipe(side: .left, _):
                trigger = .leftEdgeSwipe
            case .edgeSwipe(side: .right, _):
                trigger = .rightEdgeSwipe
            case .horizontalEdgeSwipe(edge: .top, _):
                trigger = .topEdgeSwipe
            case .horizontalEdgeSwipe(edge: .bottom, _):
                trigger = .bottomEdgeSwipe
            case .doubleTap(zone: .left):
                trigger = .leftEdgeDoubleTap
            case .doubleTap(zone: .right):
                trigger = .rightEdgeDoubleTap
            case .doubleTap(zone: .top):
                trigger = .topEdgeDoubleTap
            case .doubleTap(zone: .bottom):
                trigger = .bottomEdgeDoubleTap
            case .doubleTap(zone: .center):
                trigger = .centerDoubleTap
            }
            guard let rule = config.rule(for: trigger) else { return false }
            return rule.enabled && rule.action != .none
        }
    }

    public func reset() {
        wasModifierActive = false
        swipeAccumulator.reset()
        doubleTapDetector.reset()
    }
}
