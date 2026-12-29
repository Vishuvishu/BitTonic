import Foundation

public enum BreakPhase: String, Codable, Equatable, Sendable {
    case working
    case idle
    case paused
    case prompting
    case snoozed
    case breaking
    case celebrating
}

public struct BreakSession: Equatable, Sendable {
    public var phase: BreakPhase
    public var elapsedActiveSeconds: Int
    public var remainingBreakSeconds: Int
    public var snoozedUntil: Date?
    public var breaksCompletedToday: Int
    public var activePromptMessage: String?
    public var activeCompletionMessage: String?

    public init(
        phase: BreakPhase = .working,
        elapsedActiveSeconds: Int = 0,
        remainingBreakSeconds: Int = 0,
        snoozedUntil: Date? = nil,
        breaksCompletedToday: Int = 0,
        activePromptMessage: String? = nil,
        activeCompletionMessage: String? = nil
    ) {
        self.phase = phase
        self.elapsedActiveSeconds = elapsedActiveSeconds
        self.remainingBreakSeconds = remainingBreakSeconds
        self.snoozedUntil = snoozedUntil
        self.breaksCompletedToday = breaksCompletedToday
        self.activePromptMessage = activePromptMessage
        self.activeCompletionMessage = activeCompletionMessage
    }
}
