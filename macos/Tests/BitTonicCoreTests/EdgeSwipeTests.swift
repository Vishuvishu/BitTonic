import XCTest
@testable import BitTonicCore

final class EdgeSwipeTests: XCTestCase {
    func testZoneClassificationMatchesEdgeWidthBounds() {
        let classifier = GestureZoneClassifier()

        XCTAssertEqual(classifier.classify(normalizedX: 0.0, edgeZoneWidth: 0.18), .left)
        XCTAssertEqual(classifier.classify(normalizedX: 0.18, edgeZoneWidth: 0.18), .left)
        XCTAssertEqual(classifier.classify(normalizedX: 0.50, edgeZoneWidth: 0.18), .center)
        XCTAssertEqual(classifier.classify(normalizedX: 0.82, edgeZoneWidth: 0.18), .right)
        XCTAssertEqual(classifier.classify(normalizedX: 1.0, edgeZoneWidth: 0.18), .right)
    }

    func testDeadzoneFiltersMicroJitter() {
        let acc = EdgeSwipeAccumulator(deadzone: 0.02)
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18, swipeSensitivity: 1.0, invertSwipeDirection: false)

        let f1 = TouchFrame(timestamp: 0.00, contacts: [TouchContact(id: 1, normalizedX: 0.05, normalizedY: 0.50, phase: .began)])
        let f2 = TouchFrame(timestamp: 0.01, contacts: [TouchContact(id: 1, normalizedX: 0.05, normalizedY: 0.51, phase: .moved)])
        XCTAssertTrue(acc.process(frame: f1, config: config).isEmpty)
        XCTAssertTrue(acc.process(frame: f2, config: config).isEmpty)

        let f3 = TouchFrame(timestamp: 0.02, contacts: [TouchContact(id: 1, normalizedX: 0.05, normalizedY: 0.53, phase: .moved)])
        let events = acc.process(frame: f3, config: config)
        XCTAssertEqual(events.count, 1)
        if case let .edgeSwipe(side, delta) = events[0] {
            XCTAssertEqual(side, .left)
            XCTAssertEqual(delta, 0.03, accuracy: 0.0001)
        } else {
            XCTFail("Expected edgeSwipe event")
        }
    }

    func testSensitivityAndInvertSwipeDirection() {
        let acc = EdgeSwipeAccumulator(deadzone: 0.01)
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18, swipeSensitivity: 2.0, invertSwipeDirection: true)

        _ = acc.process(
            frame: TouchFrame(timestamp: 0.0, contacts: [TouchContact(id: 1, normalizedX: 0.95, normalizedY: 0.50, phase: .began)]),
            config: config
        )
        let events = acc.process(
            frame: TouchFrame(timestamp: 0.1, contacts: [TouchContact(id: 1, normalizedX: 0.95, normalizedY: 0.55, phase: .moved)]),
            config: config
        )
        XCTAssertEqual(events.count, 1)
        if case let .edgeSwipe(side, delta) = events[0] {
            XCTAssertEqual(side, .right)
            XCTAssertEqual(delta, -0.10, accuracy: 0.0001)
        } else {
            XCTFail("Expected inverted right edgeSwipe event")
        }
    }

    func testPalmRejectionIgnoresOversizedContacts() {
        let acc = EdgeSwipeAccumulator(deadzone: 0.01, maxPalmMajorAxis: 12.0)
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18)

        _ = acc.process(
            frame: TouchFrame(timestamp: 0.0, contacts: [TouchContact(id: 1, normalizedX: 0.05, normalizedY: 0.50, phase: .began, majorAxis: 20.0)]),
            config: config
        )
        let events = acc.process(
            frame: TouchFrame(timestamp: 0.1, contacts: [TouchContact(id: 1, normalizedX: 0.05, normalizedY: 0.65, phase: .moved, majorAxis: 20.0)]),
            config: config
        )
        XCTAssertTrue(events.isEmpty)
    }

    func testModifierInactivePassesThroughZeroEvents() {
        let recognizer = GestureRecognizer()
        let config = TrackpadConfig(enabled: true, modifierChord: [.command, .option])

        _ = recognizer.process(
            frame: TouchFrame(timestamp: 0.0, contacts: [TouchContact(id: 1, normalizedX: 0.05, normalizedY: 0.50, phase: .began)]),
            activeModifiers: [.command],
            config: config
        )
        let events = recognizer.process(
            frame: TouchFrame(timestamp: 0.1, contacts: [TouchContact(id: 1, normalizedX: 0.05, normalizedY: 0.70, phase: .moved)]),
            activeModifiers: [.command],
            config: config
        )
        XCTAssertTrue(events.isEmpty)
    }

    func testHorizontalTopAndBottomEdgeClassificationAndSwipes() {
        let classifier = GestureZoneClassifier()
        XCTAssertEqual(classifier.horizontalEdge(for: 0.90, edgeZoneWidth: 0.18), .top)
        XCTAssertEqual(classifier.horizontalEdge(for: 0.82, edgeZoneWidth: 0.18), .top)
        XCTAssertNil(classifier.horizontalEdge(for: 0.50, edgeZoneWidth: 0.18))
        XCTAssertEqual(classifier.horizontalEdge(for: 0.18, edgeZoneWidth: 0.18), .bottom)
        XCTAssertEqual(classifier.horizontalEdge(for: 0.05, edgeZoneWidth: 0.18), .bottom)

        let acc = EdgeSwipeAccumulator(deadzone: 0.02)
        let config = TrackpadConfig(enabled: true, edgeZoneWidth: 0.18, swipeSensitivity: 1.0, invertSwipeDirection: false)

        _ = acc.process(
            frame: TouchFrame(timestamp: 0.0, contacts: [TouchContact(id: 1, normalizedX: 0.45, normalizedY: 0.92, phase: .began)]),
            config: config
        )
        let topEvents = acc.process(
            frame: TouchFrame(timestamp: 0.1, contacts: [TouchContact(id: 1, normalizedX: 0.52, normalizedY: 0.92, phase: .moved)]),
            config: config
        )
        XCTAssertEqual(topEvents.count, 1)
        if case let .horizontalEdgeSwipe(edge, deltaX) = topEvents[0] {
            XCTAssertEqual(edge, .top)
            XCTAssertEqual(deltaX, 0.07, accuracy: 0.0001)
        } else {
            XCTFail("Expected top horizontalEdgeSwipe event")
        }

        acc.reset()
        _ = acc.process(
            frame: TouchFrame(timestamp: 0.2, contacts: [TouchContact(id: 2, normalizedX: 0.55, normalizedY: 0.08, phase: .began)]),
            config: config
        )
        let bottomEvents = acc.process(
            frame: TouchFrame(timestamp: 0.3, contacts: [TouchContact(id: 2, normalizedX: 0.48, normalizedY: 0.08, phase: .moved)]),
            config: config
        )
        XCTAssertEqual(bottomEvents.count, 1)
        if case let .horizontalEdgeSwipe(edge, deltaX) = bottomEvents[0] {
            XCTAssertEqual(edge, .bottom)
            XCTAssertEqual(deltaX, -0.07, accuracy: 0.0001)
        } else {
            XCTFail("Expected bottom horizontalEdgeSwipe event")
        }
    }
}
