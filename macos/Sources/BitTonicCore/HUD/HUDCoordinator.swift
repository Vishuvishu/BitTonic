import Foundation

public final class HUDCancellable {
    private var cancelAction: (() -> Void)?
    public private(set) var isCancelled = false

    public init(_ cancelAction: @escaping () -> Void) {
        self.cancelAction = cancelAction
    }

    public func cancel() {
        guard !isCancelled else { return }
        isCancelled = true
        cancelAction?()
        cancelAction = nil
    }
}

public final class HUDCoordinator: HUDCoordinatorProtocol {
    public typealias Scheduler = (_ delay: TimeInterval, _ work: @escaping () -> Void) -> HUDCancellable

    public static let transientFeedbackDuration: TimeInterval = 1.2
    public static let celebrationDuration: TimeInterval = 1.5

    public private(set) var currentHUD: HUDState = .hidden {
        didSet {
            guard currentHUD != oldValue else { return }
            onStateChange?(currentHUD)
        }
    }

    public var onStateChange: ((HUDState) -> Void)?

    private var underlyingEyeBreakHUD: HUDState = .hidden
    private var transientHideToken: HUDCancellable?
    private let scheduler: Scheduler

    public init(scheduler: Scheduler? = nil) {
        self.scheduler = scheduler ?? { delay, work in
            let item = DispatchWorkItem(block: work)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            return HUDCancellable {
                item.cancel()
            }
        }
    }

    public func presentEyeBreakPrompt(mascot: MascotID, message: String) {
        let prompt = HUDState.eyeBreakPrompt(mascot: mascot, message: message)
        underlyingEyeBreakHUD = prompt

        // Only replace current HUD if nothing higher-priority is currently showing.
        if currentHUD.priority <= prompt.priority {
            currentHUD = prompt
        }
    }

    public func updateEyeBreakCountdown(mascot: MascotID, remaining: Int, total: Int) {
        cancelTransientTimer()
        let countdown = HUDState.eyeBreakCountdown(
            mascot: mascot,
            remaining: max(0, remaining),
            total: max(1, total)
        )
        underlyingEyeBreakHUD = countdown
        currentHUD = countdown
    }

    public func presentEyeBreakCelebration(mascot: MascotID, message: String) {
        cancelTransientTimer()
        let celebrate = HUDState.eyeBreakCelebrate(mascot: mascot, message: message)
        underlyingEyeBreakHUD = celebrate
        currentHUD = celebrate
    }

    public func dismissEyeBreak() {
        underlyingEyeBreakHUD = .hidden
        if currentHUD.isEyeBreakState {
            currentHUD = .hidden
        }
    }

    public func presentMeter(kind: MeterKind, level: Double, supported: Bool) {
        let clamped = min(max(level, 0.0), 1.0)
        presentTransient(.meter(kind: kind, value: clamped, supported: supported))
    }

    public func presentActionToast(title: String, symbolName: String) {
        presentTransient(.actionToast(label: title, symbolName: symbolName))
    }

    private func presentTransient(_ state: HUDState) {
        // Priority 4 (active eye-break countdown or celebration) must never be interrupted.
        guard currentHUD.priority < HUDPriority.activeBreak else {
            return
        }

        cancelTransientTimer()
        currentHUD = state

        transientHideToken = scheduler(Self.transientFeedbackDuration) { [weak self] in
            guard let self else { return }
            self.transientHideToken = nil
            // Restore waiting eye-break prompt if one is active; otherwise collapse to hidden.
            if self.currentHUD == state {
                self.currentHUD = self.underlyingEyeBreakHUD
            }
        }
    }

    private func cancelTransientTimer() {
        transientHideToken?.cancel()
        transientHideToken = nil
    }
}
