import XCTest
@testable import BitTonicCore

final class FoundationTests: XCTestCase {
    private var tempDir: URL!
    private var prefsURL: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BitTonicTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        prefsURL = tempDir.appendingPathComponent("preferences.json")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    // MARK: - JSONPreferencesStore

    func testLoadReturnsDefaultsWhenFileMissing() {
        let store = JSONPreferencesStore(fileURL: prefsURL)
        let prefs = store.load()

        XCTAssertEqual(prefs.schemaVersion, 1)
        XCTAssertFalse(prefs.onboardingCompleted)
        XCTAssertEqual(prefs.selectedMascotId, .pip)
        XCTAssertEqual(prefs.selectedToneId, .gentle)
        XCTAssertEqual(prefs.eyeBreak.workIntervalSeconds, 1200)
        XCTAssertEqual(prefs.eyeBreak.breakDurationSeconds, 20)
        XCTAssertEqual(prefs.eyeBreak.idleResetSeconds, 300)
        XCTAssertEqual(prefs.eyeBreak.snoozeDurationSeconds, 180)
        XCTAssertFalse(prefs.trackpad.enabled)
        XCTAssertEqual(prefs.trackpad.modifierChord, [.command, .option])
        XCTAssertEqual(prefs.trackpad.rules.count, 5)
    }

    func testRoundTripPersistenceAndSchemaKeys() throws {
        let store = JSONPreferencesStore(fileURL: prefsURL)
        var prefs = UserPreferences.default
        prefs.onboardingCompleted = true
        prefs.selectedMascotId = .kibo
        prefs.selectedToneId = .playful
        prefs.launchAtLogin = true
        prefs.eyeBreak.workIntervalSeconds = 900
        prefs.eyeBreak.distanceUnit = .meters
        prefs.trackpad.enabled = true
        prefs.trackpad.edgeZoneWidth = 0.22
        prefs.trackpad.invertSwipeDirection = true

        try store.save(prefs)
        let loaded = store.load()
        XCTAssertEqual(loaded, prefs)

        let rawJSON = try Data(contentsOf: prefsURL)
        let object = try JSONSerialization.jsonObject(with: rawJSON) as? [String: Any]
        XCTAssertEqual(object?["schemaVersion"] as? Int, 1)
        XCTAssertEqual(object?["selectedMascotId"] as? String, "kibo")
        XCTAssertEqual(object?["selectedToneId"] as? String, "playful")
    }

    func testCorruptJSONFallsBackSafelyToDefaults() throws {
        try "{not valid json".data(using: .utf8)!.write(to: prefsURL)
        let store = JSONPreferencesStore(fileURL: prefsURL)
        XCTAssertEqual(store.load(), .default)
    }

    func testOutOfRangeValuesAreClampedOnSaveAndLoad() throws {
        let store = JSONPreferencesStore(fileURL: prefsURL)
        var prefs = UserPreferences.default
        prefs.eyeBreak.workIntervalSeconds = 5
        prefs.eyeBreak.breakDurationSeconds = 500
        prefs.eyeBreak.soundVolume = 2.0
        prefs.trackpad.edgeZoneWidth = 0.01
        prefs.trackpad.swipeSensitivity = 10.0
        prefs.trackpad.modifierChord = []

        try store.save(prefs)
        let loaded = store.load()

        XCTAssertEqual(loaded.eyeBreak.workIntervalSeconds, 60)
        XCTAssertEqual(loaded.eyeBreak.breakDurationSeconds, 120)
        XCTAssertEqual(loaded.eyeBreak.soundVolume, 1.0)
        XCTAssertEqual(loaded.trackpad.edgeZoneWidth, 0.08)
        XCTAssertEqual(loaded.trackpad.swipeSensitivity, 2.5)
        XCTAssertEqual(loaded.trackpad.modifierChord, [.command, .option])
    }

    // MARK: - HUDCoordinator

    func testMeterOverridesPromptAndRestoresItAfterAutoHide() {
        var scheduledActions: [() -> Void] = []
        let hud = HUDCoordinator { _, work in
            scheduledActions.append(work)
            return HUDCancellable {}
        }

        hud.presentEyeBreakPrompt(mascot: .pip, message: "Look afar")
        XCTAssertEqual(hud.currentHUD, .eyeBreakPrompt(mascot: .pip, message: "Look afar"))

        hud.presentMeter(kind: .brightness, level: 0.65, supported: true)
        XCTAssertEqual(hud.currentHUD, .meter(kind: .brightness, value: 0.65, supported: true))
        XCTAssertEqual(scheduledActions.count, 1)

        scheduledActions.removeFirst()()
        XCTAssertEqual(hud.currentHUD, .eyeBreakPrompt(mascot: .pip, message: "Look afar"))
    }

    func testTransientFeedbackDoesNotInterruptActiveCountdown() {
        let hud = HUDCoordinator { _, _ in HUDCancellable {} }

        hud.updateEyeBreakCountdown(mascot: .nori, remaining: 15, total: 20)
        hud.presentMeter(kind: .volume, level: 0.4, supported: true)
        hud.presentActionToast(title: "Muted", symbolName: "speaker.slash.fill")

        XCTAssertEqual(hud.currentHUD, .eyeBreakCountdown(mascot: .nori, remaining: 15, total: 20))
    }

    func testDismissEyeBreakCollapsesToHidden() {
        let hud = HUDCoordinator { _, _ in HUDCancellable {} }

        hud.presentEyeBreakCelebration(mascot: .sprite, message: "Nice job!")
        XCTAssertEqual(hud.currentHUD, .eyeBreakCelebrate(mascot: .sprite, message: "Nice job!"))

        hud.dismissEyeBreak()
        XCTAssertEqual(hud.currentHUD, .hidden)
    }
}
