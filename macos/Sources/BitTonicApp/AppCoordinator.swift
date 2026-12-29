import AppKit
import BitTonicCore
import BitTonicPlatformMac
import Combine
import ServiceManagement
import SwiftUI

@MainActor
final class AppCoordinator: ObservableObject {
    @Published private(set) var preferences: UserPreferences
    @Published private(set) var session: BreakSession
    @Published private(set) var hudState: HUDState = .hidden
    @Published private(set) var inputMonitoringStatus: PermissionStatus = .notDetermined
    @Published private(set) var accessibilityStatus: PermissionStatus = .notDetermined

    let preferencesStore: JSONPreferencesStore
    let hudCoordinator: HUDCoordinator
    let eyeBreakEngine: EyeBreakEngine
    let idleMonitor: IdleMonitor
    let soundPlayer: SoundPlayer
    let permissionsManager: PermissionsManager
    let trackpadEngine: TrackpadEngine
    let gestureRecognizer: GestureRecognizer
    let systemControls: MacSystemControlProvider

    private var menuBarController: MenuBarController?
    private var hudPanelController: HUDPanelController?
    private var onboardingWindow: NSWindow?
    private var preferencesWindow: NSWindow?
    private var tickTimer: Timer?
    private var activeModifiers: Set<ModifierKey> = []
    private var isTrackpadActive = false
    private var lastObservedPhase: BreakPhase = .working
    private var lastCustomSwipeTime: [EdgeSide: Date] = [:]
    private var lastHorizontalSwipeTime: [BitTonicCore.HorizontalEdge: Date] = [:]
    private let customSwipeCooldown: TimeInterval = 0.6

    init() {
        let store = JSONPreferencesStore()
        let initialPrefs = store.load()
        self.preferencesStore = store
        self.preferences = initialPrefs

        self.hudCoordinator = HUDCoordinator()
        self.eyeBreakEngine = EyeBreakEngine(
            config: initialPrefs.eyeBreak,
            selectedToneId: initialPrefs.selectedToneId
        )
        self.session = eyeBreakEngine.session
        self.idleMonitor = IdleMonitor()
        self.soundPlayer = SoundPlayer(resourceBundle: .main)
        self.permissionsManager = PermissionsManager()
        self.trackpadEngine = TrackpadEngine(permissions: permissionsManager)
        self.gestureRecognizer = GestureRecognizer()
        self.systemControls = MacSystemControlProvider()

        bindCallbacks()
        refreshPermissionStatuses()
    }

    var availableSounds: [SoundDescriptor] {
        soundPlayer.availableSounds
    }

    var preferencesFilePath: String {
        preferencesStore.fileURL.path
    }

    var isTrackpadHardwareAvailable: Bool {
        trackpadEngine.isHardwareAvailable
    }

    var hasTrackpadPermissions: Bool {
        inputMonitoringStatus == .granted
    }

    var secondsUntilNextBreak: Int {
        eyeBreakEngine.secondsUntilNextBreak
    }

    func start() {
        let menuBar = MenuBarController(coordinator: self)
        menuBar.install()
        self.menuBarController = menuBar

        self.hudPanelController = HUDPanelController(coordinator: self)

        idleMonitor.startObservingSystemEvents(
            onSleepOrLock: { [weak self] in
                Task { @MainActor in
                    self?.eyeBreakEngine.handleSleepOrLock(at: Date())
                }
            },
            onWakeOrUnlock: { [weak self] in
                Task { @MainActor in
                    guard let self else { return }
                    self.eyeBreakEngine.handleWakeOrUnlock(at: Date())
                    self.syncHUDWithSession()
                    self.menuBarController?.refresh()
                }
            }
        )

        startTickTimer()
        syncTrackpadEngine()

        openMainWindow()
    }

    func openMainWindow() {
        if !preferences.onboardingCompleted {
            showOnboardingWindow()
        } else {
            showPreferencesWindow()
        }
    }

    func stop() {
        tickTimer?.invalidate()
        tickTimer = nil
        idleMonitor.stopObservingSystemEvents()
        trackpadEngine.stop()
        soundPlayer.stopBreakAmbient()
        soundPlayer.stopSpeaking()
        menuBarController?.remove()
        hudPanelController?.hide()
    }

    // MARK: - Onboarding & Windows

    func completeOnboarding(mascot: MascotID, tone: ToneID) {
        preferences.selectedMascotId = mascot
        preferences.selectedToneId = tone
        preferences.eyeBreak.soundId = MascotRegistry.profile(for: mascot).defaultSoundId
        preferences.onboardingCompleted = true
        eyeBreakEngine.updateTone(tone)
        eyeBreakEngine.updateConfig(preferences.eyeBreak)
        savePreferences()
        onboardingWindow?.close()
        onboardingWindow = nil
    }

    func showOnboardingWindow() {
        if let existing = onboardingWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Welcome to BitTonic"
        window.isReleasedWhenClosed = false
        window.center()
        window.contentView = NSHostingView(rootView: OnboardingView(coordinator: self))
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        onboardingWindow = window
    }

    func showPreferencesWindow() {
        if let existing = preferencesWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "BitTonic Preferences"
        window.minSize = NSSize(width: 740, height: 540)
        window.isReleasedWhenClosed = false
        window.center()
        window.contentView = NSHostingView(rootView: PreferencesWindowView(coordinator: self))
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        preferencesWindow = window
    }

    // MARK: - Eye-Break Actions

    func startBreakNow() {
        eyeBreakEngine.startBreakNow()
        syncHUDWithSession()
        menuBarController?.refresh()
    }

    func playEyeBreak() {
        eyeBreakEngine.playBreak()
        syncHUDWithSession()
        menuBarController?.refresh()
    }

    func snoozeEyeBreak() {
        eyeBreakEngine.snoozeBreak(now: Date())
        syncHUDWithSession()
        menuBarController?.refresh()
    }

    func skipEyeBreak() {
        eyeBreakEngine.skipBreak()
        syncHUDWithSession()
        menuBarController?.refresh()
    }

    func toggleEyeBreakPause() {
        let shouldPause = session.phase != .paused
        eyeBreakEngine.setPaused(shouldPause)
        syncHUDWithSession()
        menuBarController?.refresh()
    }

    func previewSelectedSound() {
        soundPlayer.play(
            soundId: preferences.eyeBreak.soundId,
            volume: preferences.eyeBreak.soundVolume
        )
    }

    func previewVoiceReminder() {
        let sample = ToneRegistry.tone(for: preferences.selectedToneId).renderPrompt(
            index: 0,
            distanceUnit: preferences.eyeBreak.distanceUnit,
            durationSeconds: preferences.eyeBreak.breakDurationSeconds
        )
        soundPlayer.speak(sample, volume: preferences.eyeBreak.soundVolume)
    }

    // MARK: - Preferences Updates

    func selectMascot(_ mascot: MascotID, syncDefaultSound: Bool) {
        preferences.selectedMascotId = mascot
        if syncDefaultSound {
            preferences.eyeBreak.soundId = MascotRegistry.profile(for: mascot).defaultSoundId
            eyeBreakEngine.updateConfig(preferences.eyeBreak)
        }
        savePreferences()
        syncHUDWithSession()
        menuBarController?.refresh()
    }

    func selectTone(_ tone: ToneID) {
        preferences.selectedToneId = tone
        eyeBreakEngine.updateTone(tone)
        savePreferences()
    }

    func updateEyeBreakConfig(_ mutate: (inout EyeBreakConfig) -> Void) {
        mutate(&preferences.eyeBreak)
        preferences.eyeBreak = preferences.eyeBreak.clamped()
        eyeBreakEngine.updateConfig(preferences.eyeBreak)
        savePreferences()
        syncAudioWithCurrentSession()
        syncHUDWithSession()
        menuBarController?.refresh()
    }

    func updateTrackpadConfig(_ mutate: (inout TrackpadConfig) -> Void) {
        mutate(&preferences.trackpad)
        preferences.trackpad = preferences.trackpad.clamped()
        savePreferences()
        syncTrackpadEngine()
        menuBarController?.refresh()
    }

    func updateTrackpadRule(id: String, _ mutate: (inout TrackpadGestureRule) -> Void) {
        updateTrackpadConfig { config in
            if let index = config.rules.firstIndex(where: { $0.id == id }) {
                mutate(&config.rules[index])
            }
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        preferences.launchAtLogin = enabled
        savePreferences()

        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                // Gracefully ignore when running an unsigned/ad-hoc SwiftPM binary outside /Applications.
            }
        }
    }

    func resetPreferences() {
        if let defaults = try? preferencesStore.resetToDefaults() {
            preferences = defaults
            eyeBreakEngine.updateTone(defaults.selectedToneId)
            eyeBreakEngine.updateConfig(defaults.eyeBreak)
            gestureRecognizer.reset()
            syncTrackpadEngine()
            syncHUDWithSession()
            menuBarController?.refresh()
        }
    }

    // MARK: - Permissions

    func refreshPermissionStatuses() {
        inputMonitoringStatus = permissionsManager.inputMonitoringStatus()
        accessibilityStatus = permissionsManager.accessibilityStatus()
        syncTrackpadEngine()
    }

    func openPermissionSettings(_ permission: RequiredPermission) {
        permissionsManager.openSystemSettings(for: permission)
    }

    // MARK: - Private Wiring

    private func bindCallbacks() {
        hudCoordinator.onStateChange = { [weak self] state in
            Task { @MainActor in
                guard let self else { return }
                self.hudState = state
                self.hudPanelController?.update(for: state)
            }
        }

        eyeBreakEngine.onSessionChange = { [weak self] next in
            Task { @MainActor in
                guard let self else { return }
                let previousPhase = self.lastObservedPhase
                self.session = next
                self.lastObservedPhase = next.phase
                if previousPhase != next.phase {
                    self.handlePhaseTransition(from: previousPhase, to: next.phase)
                }
                self.syncHUDWithSession()
                self.menuBarController?.refresh()
            }
        }

        eyeBreakEngine.onBreakCompleted = { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.soundPlayer.stopBreakAmbient()
                guard self.preferences.eyeBreak.soundEnabled else { return }
                self.soundPlayer.play(
                    soundId: self.preferences.eyeBreak.soundId,
                    volume: self.preferences.eyeBreak.soundVolume
                )
            }
        }
    }

    private func handlePhaseTransition(from previous: BreakPhase, to next: BreakPhase) {
        switch next {
        case .prompting:
            soundPlayer.stopBreakAmbient()
            if preferences.eyeBreak.speakReminderEnabled {
                let message = session.activePromptMessage
                    ?? "Look far away at \(preferences.eyeBreak.distanceUnit.formattedDistance) for \(preferences.eyeBreak.breakDurationSeconds) seconds."
                soundPlayer.speak(message, volume: preferences.eyeBreak.soundVolume)
            }

        case .breaking:
            soundPlayer.stopSpeaking()
            if preferences.eyeBreak.soundEnabled && preferences.eyeBreak.breakAmbientSoundEnabled {
                soundPlayer.startBreakAmbient(volume: preferences.eyeBreak.soundVolume)
            }

        case .celebrating:
            soundPlayer.stopSpeaking()
            soundPlayer.stopBreakAmbient()

        case .working, .idle, .paused, .snoozed:
            soundPlayer.stopSpeaking()
            soundPlayer.stopBreakAmbient()
        }
    }

    private func syncAudioWithCurrentSession() {
        if session.phase == .breaking {
            if preferences.eyeBreak.soundEnabled && preferences.eyeBreak.breakAmbientSoundEnabled {
                soundPlayer.startBreakAmbient(volume: preferences.eyeBreak.soundVolume)
            } else {
                soundPlayer.stopBreakAmbient()
            }
        }
        if !preferences.eyeBreak.speakReminderEnabled {
            soundPlayer.stopSpeaking()
        }
    }

    private func startTickTimer() {
        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let idle = self.idleMonitor.idleSeconds()
                let isActive = idle < TimeInterval(self.preferences.eyeBreak.idleResetSeconds)
                let fullScreen = self.preferences.eyeBreak.pauseDuringFullScreen
                    ? self.idleMonitor.isFrontmostFullScreen()
                    : false

                self.eyeBreakEngine.tick(
                    now: Date(),
                    isUserActive: isActive,
                    idleDuration: idle,
                    isFullScreenSuppressed: fullScreen
                )
                self.menuBarController?.refresh()
            }
        }
    }

    private func syncHUDWithSession() {
        let mascot = preferences.selectedMascotId
        switch session.phase {
        case .prompting:
            hudCoordinator.presentEyeBreakPrompt(
                mascot: mascot,
                message: session.activePromptMessage ?? "Time for a quick 20-second eye break."
            )
        case .breaking:
            hudCoordinator.updateEyeBreakCountdown(
                mascot: mascot,
                remaining: session.remainingBreakSeconds,
                total: preferences.eyeBreak.breakDurationSeconds
            )
        case .celebrating:
            hudCoordinator.presentEyeBreakCelebration(
                mascot: mascot,
                message: session.activeCompletionMessage ?? "Nice rest!"
            )
        case .working, .idle, .paused, .snoozed:
            hudCoordinator.dismissEyeBreak()
        }
    }

    private func syncTrackpadEngine() {
        let shouldRun = preferences.trackpad.enabled
            && trackpadEngine.isHardwareAvailable
            && trackpadEngine.hasRequiredPermissions

        guard shouldRun else {
            if isTrackpadActive {
                trackpadEngine.stop()
                isTrackpadActive = false
            }
            gestureRecognizer.reset()
            activeModifiers = []
            return
        }

        guard !isTrackpadActive else { return }

        do {
            try trackpadEngine.start(
                onTouchFrame: { [weak self] frame in
                    Task { @MainActor in
                        self?.handleTouchFrame(frame)
                    }
                },
                onModifierChange: { [weak self] modifiers in
                    Task { @MainActor in
                        guard let self else { return }
                        self.activeModifiers = modifiers
                        let required = Set(self.preferences.trackpad.modifierChord)
                        if modifiers != required {
                            self.gestureRecognizer.reset()
                        }
                    }
                }
            )
            isTrackpadActive = true
        } catch {
            // Gracefully leave eye-break module running if trackpad cannot start.
            trackpadEngine.stop()
            isTrackpadActive = false
        }
    }

    private func handleTouchFrame(_ frame: TouchFrame) {
        let gestures = gestureRecognizer.process(
            frame: frame,
            activeModifiers: activeModifiers,
            config: preferences.trackpad
        )

        for gesture in gestures {
            switch gesture {
            case let .edgeSwipe(side, deltaY):
                let trigger: GestureTrigger = (side == .left) ? .leftEdgeSwipe : .rightEdgeSwipe
                guard let rule = preferences.trackpad.rule(for: trigger), rule.enabled else { continue }
                if rule.action == .customSwipe {
                    // Enforce cooldown and minimum swipe travel so one swipe fires once.
                    guard abs(deltaY) >= 0.018 else { continue }
                    let now = Date()
                    if let last = lastCustomSwipeTime[side], now.timeIntervalSince(last) < customSwipeCooldown {
                        continue
                    }
                    lastCustomSwipeTime[side] = now
                    let directionalAction = (deltaY > 0 ? rule.customUpAction : rule.customDownAction) ?? .none
                    dispatch(action: directionalAction, delta: 0)
                } else {
                    dispatch(action: rule.action, delta: deltaY)
                }

            case let .horizontalEdgeSwipe(edge, deltaX):
                let trigger: GestureTrigger = (edge == .top) ? .topEdgeSwipe : .bottomEdgeSwipe
                guard let rule = preferences.trackpad.rule(for: trigger), rule.enabled else { continue }
                if rule.action == .customSwipe {
                    guard abs(deltaX) >= 0.018 else { continue }
                    let now = Date()
                    if let last = lastHorizontalSwipeTime[edge], now.timeIntervalSince(last) < customSwipeCooldown {
                        continue
                    }
                    lastHorizontalSwipeTime[edge] = now
                    let directionalAction = (deltaX < 0 ? rule.customLeftAction : rule.customRightAction) ?? .none
                    dispatch(action: directionalAction, delta: 0)
                } else {
                    dispatch(action: rule.action, delta: deltaX)
                }

            case let .doubleTap(zone):
                let trigger: GestureTrigger
                switch zone {
                case .left: trigger = .leftEdgeDoubleTap
                case .right: trigger = .rightEdgeDoubleTap
                case .top: trigger = .topEdgeDoubleTap
                case .bottom: trigger = .bottomEdgeDoubleTap
                case .center: trigger = .centerDoubleTap
                }
                guard let rule = preferences.trackpad.rule(for: trigger), rule.enabled else { continue }
                dispatch(action: rule.action, delta: 0)
            }
        }
    }

    private func dispatch(action: TrackpadAction, delta: Double) {
        switch action {
        case .adjustBrightness:
            let result = systemControls.adjustBrightness(delta: delta)
            switch result {
            case let .success(level):
                hudCoordinator.presentMeter(kind: .brightness, level: level, supported: true)
            case .unsupported:
                hudCoordinator.presentMeter(kind: .brightness, level: 0, supported: false)
            default:
                break
            }

        case .adjustVolume:
            if case let .success(level) = systemControls.adjustVolume(delta: delta) {
                hudCoordinator.presentMeter(kind: .volume, level: level, supported: true)
            }

        case .toggleMute:
            if case let .success(isMuted) = systemControls.toggleMute() {
                hudCoordinator.presentActionToast(
                    title: isMuted ? "Muted" : "Unmuted",
                    symbolName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
                )
            }

        case .mediaPlayPause:
            _ = systemControls.mediaPlayPause()
            hudCoordinator.presentActionToast(title: "Play / Pause", symbolName: "playpause.fill")

        case .startEyeBreakNow:
            startBreakNow()

        case .toggleEyeBreakPause:
            toggleEyeBreakPause()
            let paused = session.phase == .paused
            hudCoordinator.presentActionToast(
                title: paused ? "Breaks Paused" : "Breaks Resumed",
                symbolName: paused ? "pause.circle.fill" : "play.circle.fill"
            )

        case .lockScreen:
            hudCoordinator.presentActionToast(title: "Locking Screen", symbolName: "lock.fill")
            _ = systemControls.lockScreen()

        case .customSwipe, .none:
            break
        }
    }

    private func savePreferences() {
        try? preferencesStore.save(preferences)
    }
}
