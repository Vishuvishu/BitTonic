import XCTest
@testable import BitTonicCore

final class DoubleTapTests: XCTestCase {
    private func performTap(
        detector: DoubleTapDetector,
        config: TrackpadConfig,
        id: Int,
        x: Double,
        y: Double,
        start: TimeInterval,
        duration: TimeInterval = 0.08
    ) -> [RecognizedGesture] {
        var out: [RecognizedGesture] = []
        out += detector.process(
            frame: TouchFrame(timestamp: start, contacts: [TouchContact(id: id, normalizedX: x, normalizedY: y, phase: .began)]),
            config: config
        )
        out += detector.process(
            frame: TouchFrame(timestamp: start + duration, contacts: [TouchContact(id: id, normalizedX: x, normalizedY: y, phase: .ended)]),
            config: config
        )
        return out
    }

    func testDoubleTapWithinWindowTriggersOnce() {
        let detector = DoubleTapDetector()
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18)

        let first = performTap(detector: detector, config: config, id: 1, x: 0.08, y: 0.5, start: 0.0)
        XCTAssertTrue(first.isEmpty)

        let second = performTap(detector: detector, config: config, id: 2, x: 0.08, y: 0.5, start: 0.20)
        XCTAssertEqual(second, [.doubleTap(zone: .left)])

        // Third tap should not immediately trigger another double tap.
        let third = performTap(detector: detector, config: config, id: 3, x: 0.08, y: 0.5, start: 0.35)
        XCTAssertTrue(third.isEmpty)
    }

    func testTooSlowInterTapDoesNotTrigger() {
        let detector = DoubleTapDetector(maxInterTapInterval: 0.28)
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18)

        _ = performTap(detector: detector, config: config, id: 1, x: 0.90, y: 0.5, start: 0.0, duration: 0.05)
        let second = performTap(detector: detector, config: config, id: 2, x: 0.90, y: 0.5, start: 0.50, duration: 0.05)
        XCTAssertTrue(second.isEmpty)
    }

    func testExcessiveTravelCancelsTap() {
        let detector = DoubleTapDetector(maxTravelDistance: 0.06)
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18)

        _ = detector.process(
            frame: TouchFrame(timestamp: 0.0, contacts: [TouchContact(id: 1, normalizedX: 0.50, normalizedY: 0.50, phase: .began)]),
            config: config
        )
        _ = detector.process(
            frame: TouchFrame(timestamp: 0.04, contacts: [TouchContact(id: 1, normalizedX: 0.50, normalizedY: 0.70, phase: .moved)]),
            config: config
        )
        _ = detector.process(
            frame: TouchFrame(timestamp: 0.08, contacts: [TouchContact(id: 1, normalizedX: 0.50, normalizedY: 0.70, phase: .ended)]),
            config: config
        )
        let second = performTap(detector: detector, config: config, id: 2, x: 0.50, y: 0.50, start: 0.18)
        XCTAssertTrue(second.isEmpty)
    }

    func testRecognizerFiltersDisabledCenterRuleAndResetsOnModifierRelease() {
        let recognizer = GestureRecognizer()
        let config = TrackpadConfig(enabled: true, modifierChord: [.command, .option])

        // Center double tap is disabled by default -> filtered out.
        let begin1 = TouchFrame(timestamp: 0.0, contacts: [TouchContact(id: 1, normalizedX: 0.50, normalizedY: 0.50, phase: .began)])
        let end1 = TouchFrame(timestamp: 0.06, contacts: [TouchContact(id: 1, normalizedX: 0.50, normalizedY: 0.50, phase: .ended)])
        let begin2 = TouchFrame(timestamp: 0.15, contacts: [TouchContact(id: 2, normalizedX: 0.50, normalizedY: 0.50, phase: .began)])
        let end2 = TouchFrame(timestamp: 0.21, contacts: [TouchContact(id: 2, normalizedX: 0.50, normalizedY: 0.50, phase: .ended)])

        XCTAssertTrue(recognizer.process(frame: begin1, activeModifiers: [.command, .option], config: config).isEmpty)
        XCTAssertTrue(recognizer.process(frame: end1, activeModifiers: [.command, .option], config: config).isEmpty)
        XCTAssertTrue(recognizer.process(frame: begin2, activeModifiers: [.command, .option], config: config).isEmpty)
        XCTAssertTrue(recognizer.process(frame: end2, activeModifiers: [.command, .option], config: config).isEmpty)

        // Release modifier between two left taps -> must not trigger.
        _ = recognizer.process(
            frame: TouchFrame(timestamp: 1.0, contacts: [TouchContact(id: 3, normalizedX: 0.05, normalizedY: 0.5, phase: .began)]),
            activeModifiers: [.command, .option],
            config: config
        )
        _ = recognizer.process(
            frame: TouchFrame(timestamp: 1.05, contacts: [TouchContact(id: 3, normalizedX: 0.05, normalizedY: 0.5, phase: .ended)]),
            activeModifiers: [.command, .option],
            config: config
        )
        _ = recognizer.process(
            frame: TouchFrame(timestamp: 1.10, contacts: []),
            activeModifiers: [],
            config: config
        )
        _ = recognizer.process(
            frame: TouchFrame(timestamp: 1.15, contacts: [TouchContact(id: 4, normalizedX: 0.05, normalizedY: 0.5, phase: .began)]),
            activeModifiers: [.command, .option],
            config: config
        )
        let afterRelease = recognizer.process(
            frame: TouchFrame(timestamp: 1.20, contacts: [TouchContact(id: 4, normalizedX: 0.05, normalizedY: 0.5, phase: .ended)]),
            activeModifiers: [.command, .option],
            config: config
        )
        XCTAssertTrue(afterRelease.isEmpty)
    }

    func testTopAndBottomDoubleTapZones() {
        let detector = DoubleTapDetector()
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18)

        _ = performTap(detector: detector, config: config, id: 1, x: 0.50, y: 0.92, start: 0.0)
        let topResult = performTap(detector: detector, config: config, id: 2, x: 0.50, y: 0.92, start: 0.18)
        XCTAssertEqual(topResult, [.doubleTap(zone: .top)])

        _ = performTap(detector: detector, config: config, id: 3, x: 0.50, y: 0.08, start: 1.0)
        let bottomResult = performTap(detector: detector, config: config, id: 4, x: 0.50, y: 0.08, start: 1.18)
        XCTAssertEqual(bottomResult, [.doubleTap(zone: .bottom)])
    }
}
