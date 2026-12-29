import XCTest
@testable import BitTonicCore

final class EyeBreakEngineTests: XCTestCase {
    private var baseDate: Date!
    private var testConfig: EyeBreakConfig!

    override func setUp() {
        baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        testConfig = EyeBreakConfig(
            enabled: true,
            workIntervalSeconds: 60,
            breakDurationSeconds: 5,
            idleResetSeconds: 30,
            snoozeDurationSeconds: 60,
            distanceUnit: .feet,
            soundEnabled: true,
            soundId: "chime_soft",
            soundVolume: 0.7,
            pauseDuringFullScreen: true
        )
    }

    func testFullFlowWorkingToPromptingToBreakingToCelebratingToWorking() {
        let engine = EyeBreakEngine(config: testConfig, selectedToneId: .gentle, celebrationDuration: 1.5, now: baseDate)
        var completionCallbackCount = 0
        engine.onBreakCompleted = { completionCallbackCount += 1 }

        for i in 1...60 {
            engine.tick(
                now: baseDate.addingTimeInterval(Double(i)),
                isUserActive: true,
                idleDuration: 0,
                isFullScreenSuppressed: false
            )
        }

        XCTAssertEqual(engine.session.phase, .prompting)
        XCTAssertNotNil(engine.session.activePromptMessage)

        engine.playBreak()
        XCTAssertEqual(engine.session.phase, .breaking)
        XCTAssertEqual(engine.session.remainingBreakSeconds, 5)

        for i in 61...65 {
            engine.tick(
                now: baseDate.addingTimeInterval(Double(i)),
                isUserActive: true,
                idleDuration: 0,
                isFullScreenSuppressed: false
            )
        }

        XCTAssertEqual(engine.session.phase, .celebrating)
        XCTAssertEqual(engine.session.breaksCompletedToday, 1)
        XCTAssertEqual(completionCallbackCount, 1)
        XCTAssertNotNil(engine.session.activeCompletionMessage)

        engine.tick(
            now: baseDate.addingTimeInterval(67.0),
            isUserActive: true,
            idleDuration: 0,
            isFullScreenSuppressed: false
        )

        XCTAssertEqual(engine.session.phase, .working)
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 0)
    }

    func testDuplicatePlayClicksDoNotResetCountdown() {
        let engine = EyeBreakEngine(config: testConfig, now: baseDate)
        engine.startBreakNow()
        XCTAssertEqual(engine.session.phase, .prompting)

        engine.playBreak()
        XCTAssertEqual(engine.session.remainingBreakSeconds, 5)

        engine.tick(now: baseDate.addingTimeInterval(1), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        XCTAssertEqual(engine.session.remainingBreakSeconds, 4)

        // Second Play click must be ignored
        engine.playBreak()
        XCTAssertEqual(engine.session.remainingBreakSeconds, 4)
    }

    func testSnoozeAndExpiration() {
        let engine = EyeBreakEngine(config: testConfig, now: baseDate)
        engine.startBreakNow()
        engine.snoozeBreak(now: baseDate)
        XCTAssertEqual(engine.session.phase, .snoozed)

        engine.tick(now: baseDate.addingTimeInterval(30), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        XCTAssertEqual(engine.session.phase, .snoozed)

        engine.tick(now: baseDate.addingTimeInterval(60), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        XCTAssertEqual(engine.session.phase, .prompting)
    }

    func testSkipResetsCycleImmediately() {
        let engine = EyeBreakEngine(config: testConfig, now: baseDate)
        for i in 1...40 {
            engine.tick(now: baseDate.addingTimeInterval(Double(i)), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        }
        engine.startBreakNow()
        engine.skipBreak()

        XCTAssertEqual(engine.session.phase, .working)
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 0)
    }

    func testIdleResetClearsElapsedTime() {
        let engine = EyeBreakEngine(config: testConfig, now: baseDate)
        for i in 1...25 {
            engine.tick(now: baseDate.addingTimeInterval(Double(i)), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        }
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 25)

        engine.tick(now: baseDate.addingTimeInterval(60), isUserActive: false, idleDuration: 35, isFullScreenSuppressed: false)
        XCTAssertEqual(engine.session.phase, .idle)
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 0)

        engine.tick(now: baseDate.addingTimeInterval(61), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        XCTAssertEqual(engine.session.phase, .working)
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 0)
    }

    func testSleepWakeResetsWhenAwayExceedsThreshold() {
        let engine = EyeBreakEngine(config: testConfig, now: baseDate)
        for i in 1...45 {
            engine.tick(now: baseDate.addingTimeInterval(Double(i)), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        }

        let sleepDate = baseDate.addingTimeInterval(46)
        engine.handleSleepOrLock(at: sleepDate)
        engine.handleWakeOrUnlock(at: sleepDate.addingTimeInterval(40))
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 0)
    }

    func testSleepWakePreservesWhenAwayIsShort() {
        let engine = EyeBreakEngine(config: testConfig, now: baseDate)
        for i in 1...45 {
            engine.tick(now: baseDate.addingTimeInterval(Double(i)), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        }

        let sleepDate = baseDate.addingTimeInterval(46)
        engine.handleSleepOrLock(at: sleepDate)
        engine.handleWakeOrUnlock(at: sleepDate.addingTimeInterval(10))
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 45)
    }

    func testMidnightResetsDailyBreakCounter() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let day1 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 29, hour: 23, minute: 59, second: 0))!
        let day2 = day1.addingTimeInterval(120)

        let engine = EyeBreakEngine(config: testConfig, calendar: calendar, now: day1)
        engine.startBreakNow()
        engine.playBreak()
        for i in 1...5 {
            engine.tick(now: day1.addingTimeInterval(Double(i)), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        }
        XCTAssertEqual(engine.session.breaksCompletedToday, 1)

        engine.tick(now: day2, isUserActive: true, idleDuration: 0, isFullScreenSuppressed: false)
        XCTAssertEqual(engine.session.breaksCompletedToday, 0)
    }

    func testFullScreenSuppressionHoldsPrompt() {
        let engine = EyeBreakEngine(config: testConfig, now: baseDate)
        for i in 1...70 {
            engine.tick(now: baseDate.addingTimeInterval(Double(i)), isUserActive: true, idleDuration: 0, isFullScreenSuppressed: true)
        }
        XCTAssertEqual(engine.session.phase, .working)
        XCTAssertEqual(engine.session.elapsedActiveSeconds, 0)
    }
}
