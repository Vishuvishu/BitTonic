import Foundation

public enum HUDPriority {
    public static let hidden = 0
    public static let prompt = 2
    public static let transientFeedback = 3
    public static let activeBreak = 4
}

public enum HUDState: Equatable, Sendable {
    case hidden
    case meter(kind: MeterKind, value: Double, supported: Bool)
    case actionToast(label: String, symbolName: String)
    case eyeBreakPrompt(mascot: MascotID, message: String)
    case eyeBreakCountdown(mascot: MascotID, remaining: Int, total: Int)
    case eyeBreakCelebrate(mascot: MascotID, message: String)

    public var priority: Int {
        switch self {
        case .hidden:
            return HUDPriority.hidden
        case .eyeBreakPrompt:
            return HUDPriority.prompt
        case .meter, .actionToast:
            return HUDPriority.transientFeedback
        case .eyeBreakCountdown, .eyeBreakCelebrate:
            return HUDPriority.activeBreak
        }
    }

    public var isEyeBreakState: Bool {
        switch self {
        case .eyeBreakPrompt, .eyeBreakCountdown, .eyeBreakCelebrate:
            return true
        case .hidden, .meter, .actionToast:
            return false
        }
    }
}
