import Foundation

public final class EyeBreakEngine: EyeBreakEngineProtocol {
    public private(set) var session: BreakSession {
        didSet {
            guard session != oldValue else { return }
            onSessionChange?(session)
        }
    }

    public private(set) var config: EyeBreakConfig
    public private(set) var selectedToneId: ToneID
    public let celebrationDuration: TimeInterval

    public var onSessionChange: ((BreakSession) -> Void)?
    public var onBreakCompleted: (() -> Void)?

    private let calendar: Calendar
    private var lastDayStart: Date
    private var sleepOrLockStartedAt: Date?
    private var celebrationStartedAt: Date?
    private var messageIndex: Int = 0
    private var phaseBeforePause: BreakPhase = .working

    public init(
        config: EyeBreakConfig = EyeBreakConfig(),
        selectedToneId: ToneID = .gentle,
        celebrationDuration: TimeInterval = HUDCoordinator.celebrationDuration,
        calendar: Calendar = .current,
        now: Date = Date()
    ) {
        self.config = config.clamped()
        self.selectedToneId = selectedToneId
        self.celebrationDuration = celebrationDuration
        self.calendar = calendar
        self.lastDayStart = calendar.startOfDay(for: now)
        self.session = BreakSession(phase: config.enabled ? .working : .paused)
    }

    public func updateConfig(_ config: EyeBreakConfig) {
        let clamped = config.clamped()
        let wasEnabled = self.config.enabled
        self.config = clamped

        if !clamped.enabled && session.phase != .paused {
            phaseBeforePause = (session.phase == .working || session.phase == .snoozed) ? session.phase : .working
            session.phase = .paused
            session.activePromptMessage = nil
            session.activeCompletionMessage = nil
            session.remainingBreakSeconds = 0
            session.snoozedUntil = nil
            celebrationStartedAt = nil
        } else if clamped.enabled && !wasEnabled && session.phase == .paused {
            session.phase = .working
            session.elapsedActiveSeconds = 0
        }
    }

    public func updateTone(_ toneId: ToneID) {
        self.selectedToneId = toneId
    }

    public func tick(
        now: Date,
        isUserActive: Bool,
        idleDuration: TimeInterval,
        isFullScreenSuppressed: Bool
    ) {
        resetDailyCounterIfNeeded(for: now)

        guard config.enabled else { return }

        let shouldSuppress = config.pauseDuringFullScreen && isFullScreenSuppressed

        switch session.phase {
        case .paused:
            return

        case .idle:
            if isUserActive && idleDuration < TimeInterval(config.idleResetSeconds) {
                session.phase = .working
                session.elapsedActiveSeconds = 0
            }

        case .working:
            if idleDuration >= TimeInterval(config.idleResetSeconds) {
                session.phase = .idle
                session.elapsedActiveSeconds = 0
                return
            }

            guard isUserActive else { return }

            if shouldSuppress {
                return
            }

            session.elapsedActiveSeconds += 1
            if session.elapsedActiveSeconds >= config.workIntervalSeconds {
                enterPrompting()
            }

        case .snoozed:
            if idleDuration >= TimeInterval(config.idleResetSeconds) {
                session.phase = .idle
                session.elapsedActiveSeconds = 0
                session.snoozedUntil = nil
                return
            }

            guard let until = session.snoozedUntil else {
                session.phase = .working
                return
            }

            if now >= until && !shouldSuppress {
                session.snoozedUntil = nil
                enterPrompting()
            }

        case .prompting:
            if idleDuration >= TimeInterval(config.idleResetSeconds) {
                session.phase = .idle
                session.elapsedActiveSeconds = 0
                session.activePromptMessage = nil
            }

        case .breaking:
            if session.remainingBreakSeconds > 1 {
                session.remainingBreakSeconds -= 1
            } else {
                session.remainingBreakSeconds = 0
                session.breaksCompletedToday += 1
                session.activeCompletionMessage = renderCompletionMessage()
                session.phase = .celebrating
                celebrationStartedAt = now
                onBreakCompleted?()
            }

        case .celebrating:
            let started = celebrationStartedAt ?? now
            if now.timeIntervalSince(started) >= celebrationDuration {
                celebrationStartedAt = nil
                session.activeCompletionMessage = nil
                session.activePromptMessage = nil
                session.elapsedActiveSeconds = 0
                session.remainingBreakSeconds = 0
                session.phase = .working
            }
        }
    }

    public func startBreakNow() {
        guard config.enabled else { return }
        guard session.phase != .breaking && session.phase != .celebrating else { return }
        session.snoozedUntil = nil
        enterPrompting()
    }

    public func playBreak() {
        // Strictly guarded so duplicate Play clicks cannot restart or stack countdowns.
        guard session.phase == .prompting else { return }
        session.activePromptMessage = nil
        session.remainingBreakSeconds = config.breakDurationSeconds
        session.phase = .breaking
    }

    public func snoozeBreak(now: Date) {
        guard session.phase == .prompting else { return }
        session.activePromptMessage = nil
        session.snoozedUntil = now.addingTimeInterval(TimeInterval(config.snoozeDurationSeconds))
        session.phase = .snoozed
    }

    public func skipBreak() {
        guard session.phase == .prompting || session.phase == .breaking || session.phase == .snoozed else {
            return
        }
        session.activePromptMessage = nil
        session.activeCompletionMessage = nil
        session.remainingBreakSeconds = 0
        session.snoozedUntil = nil
        session.elapsedActiveSeconds = 0
        celebrationStartedAt = nil
        session.phase = config.enabled ? .working : .paused
    }

    public func setPaused(_ paused: Bool) {
        if paused {
            guard session.phase != .paused else { return }
            phaseBeforePause = session.phase
            session.phase = .paused
            session.activePromptMessage = nil
            session.activeCompletionMessage = nil
            session.remainingBreakSeconds = 0
            session.snoozedUntil = nil
            celebrationStartedAt = nil
        } else {
            guard session.phase == .paused else { return }
            session.phase = (phaseBeforePause == .snoozed && session.snoozedUntil != nil) ? .snoozed : .working
        }
    }

    public func handleSleepOrLock(at date: Date) {
        if sleepOrLockStartedAt == nil {
            sleepOrLockStartedAt = date
        }
    }

    public func handleWakeOrUnlock(at date: Date) {
        resetDailyCounterIfNeeded(for: date)
        guard let startedAt = sleepOrLockStartedAt else { return }
        sleepOrLockStartedAt = nil

        let awayDuration = date.timeIntervalSince(startedAt)
        if awayDuration >= TimeInterval(config.idleResetSeconds) {
            session.elapsedActiveSeconds = 0
            session.remainingBreakSeconds = 0
            session.snoozedUntil = nil
            session.activePromptMessage = nil
            session.activeCompletionMessage = nil
            celebrationStartedAt = nil
            if session.phase != .paused {
                session.phase = .working
            }
        }
    }

    public var secondsUntilNextBreak: Int {
        max(0, config.workIntervalSeconds - session.elapsedActiveSeconds)
    }

    private func enterPrompting() {
        let tone = ToneRegistry.tone(for: selectedToneId)
        session.activePromptMessage = tone.renderPrompt(
            index: messageIndex,
            distanceUnit: config.distanceUnit,
            durationSeconds: config.breakDurationSeconds
        )
        messageIndex += 1
        session.phase = .prompting
    }

    private func renderCompletionMessage() -> String {
        let tone = ToneRegistry.tone(for: selectedToneId)
        return tone.renderCompletion(
            index: messageIndex,
            distanceUnit: config.distanceUnit,
            durationSeconds: config.breakDurationSeconds
        )
    }

    private func resetDailyCounterIfNeeded(for now: Date) {
        let todayStart = calendar.startOfDay(for: now)
        if todayStart > lastDayStart {
            lastDayStart = todayStart
            session.breaksCompletedToday = 0
        }
    }
}
