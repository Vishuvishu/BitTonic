import Foundation

// MARK: - 1. PreferencesStoreProtocol

public protocol PreferencesStoreProtocol: AnyObject {
    func load() -> UserPreferences
    func save(_ preferences: UserPreferences) throws
    func resetToDefaults() throws -> UserPreferences
}

// MARK: - 2. EyeBreakEngineProtocol

public protocol EyeBreakEngineProtocol: AnyObject {
    var session: BreakSession { get }
    func tick(now: Date, isUserActive: Bool, idleDuration: TimeInterval, isFullScreenSuppressed: Bool)
    func startBreakNow()
    func playBreak()
    func snoozeBreak(now: Date)
    func skipBreak()
    func setPaused(_ paused: Bool)
    func handleSleepOrLock(at date: Date)
    func handleWakeOrUnlock(at date: Date)
    func updateConfig(_ config: EyeBreakConfig)
}

public extension EyeBreakEngineProtocol {
    func snoozeBreak() {
        snoozeBreak(now: Date())
    }
}

// MARK: - 3. HUDCoordinatorProtocol

public protocol HUDCoordinatorProtocol: AnyObject {
    var currentHUD: HUDState { get }
    func presentEyeBreakPrompt(mascot: MascotID, message: String)
    func updateEyeBreakCountdown(mascot: MascotID, remaining: Int, total: Int)
    func presentEyeBreakCelebration(mascot: MascotID, message: String)
    func dismissEyeBreak()
    func presentMeter(kind: MeterKind, level: Double, supported: Bool)
    func presentActionToast(title: String, symbolName: String)
}

// MARK: - 4. TrackpadInputProviderProtocol

public protocol TrackpadInputProviderProtocol: AnyObject {
    var isHardwareAvailable: Bool { get }
    var hasRequiredPermissions: Bool { get }
    func start(
        onTouchFrame: @escaping (TouchFrame) -> Void,
        onModifierChange: @escaping (Set<ModifierKey>) -> Void
    ) throws
    func stop()
}

// MARK: - 5. GestureRecognizerProtocol

public protocol GestureRecognizerProtocol: AnyObject {
    func process(frame: TouchFrame, activeModifiers: Set<ModifierKey>, config: TrackpadConfig) -> [RecognizedGesture]
    func reset()
}

// MARK: - 6. SystemControlProviderProtocol

public protocol SystemControlProviderProtocol: AnyObject {
    func adjustBrightness(delta: Double) -> ControlResult<Double>
    func adjustVolume(delta: Double) -> ControlResult<Double>
    func toggleMute() -> ControlResult<Bool>
    func mediaPlayPause() -> ControlResult<Void>
    func lockScreen() -> ControlResult<Void>
}

// MARK: - 7. IdleMonitorProviderProtocol

public protocol IdleMonitorProviderProtocol: AnyObject {
    func idleSeconds() -> TimeInterval
    func isFrontmostFullScreen() -> Bool
    func startObservingSystemEvents(
        onSleepOrLock: @escaping () -> Void,
        onWakeOrUnlock: @escaping () -> Void
    )
    func stopObservingSystemEvents()
}

// MARK: - 8. SoundPlayerProviderProtocol

public protocol SoundPlayerProviderProtocol: AnyObject {
    func play(soundId: String, volume: Double)
    var availableSounds: [SoundDescriptor] { get }
}

// MARK: - 9. PermissionsProviderProtocol

public protocol PermissionsProviderProtocol: AnyObject {
    func inputMonitoringStatus() -> PermissionStatus
    func accessibilityStatus() -> PermissionStatus
    func openSystemSettings(for permission: RequiredPermission)
}
