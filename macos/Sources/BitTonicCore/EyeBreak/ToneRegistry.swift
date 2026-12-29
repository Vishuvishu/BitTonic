import Foundation

public struct ReminderTone: Identifiable, Equatable, Sendable {
    public let id: ToneID
    public let displayName: String
    public let description: String
    public let promptTemplates: [String]
    public let completionTemplates: [String]

    public init(
        id: ToneID,
        displayName: String,
        description: String,
        promptTemplates: [String],
        completionTemplates: [String]
    ) {
        self.id = id
        self.displayName = displayName
        self.description = description
        self.promptTemplates = promptTemplates
        self.completionTemplates = completionTemplates
    }

    public func renderPrompt(
        index: Int,
        distanceUnit: DistanceUnit,
        durationSeconds: Int
    ) -> String {
        guard !promptTemplates.isEmpty else {
            return "Look \(distanceUnit.formattedDistance) away for \(durationSeconds)s."
        }
        let template = promptTemplates[abs(index) % promptTemplates.count]
        return Self.substitute(template, distanceUnit: distanceUnit, durationSeconds: durationSeconds)
    }

    public func renderCompletion(
        index: Int,
        distanceUnit: DistanceUnit,
        durationSeconds: Int
    ) -> String {
        guard !completionTemplates.isEmpty else {
            return "Eyes refreshed!"
        }
        let template = completionTemplates[abs(index) % completionTemplates.count]
        return Self.substitute(template, distanceUnit: distanceUnit, durationSeconds: durationSeconds)
    }

    private static func substitute(
        _ template: String,
        distanceUnit: DistanceUnit,
        durationSeconds: Int
    ) -> String {
        template
            .replacingOccurrences(of: "{distance}", with: distanceUnit.formattedDistance)
            .replacingOccurrences(of: "{duration}", with: "\(durationSeconds)s")
    }
}

public enum ToneRegistry {
    public static let all: [ReminderTone] = [
        ReminderTone(
            id: .gentle,
            displayName: "Gentle",
            description: "Warm, soft nudges for calm eyes.",
            promptTemplates: [
                "Hey friend, soft eyes — glance {distance} away for {duration}.",
                "Let your gaze drift {distance} into the distance for {duration}.",
                "Time for a tiny breather. Rest your eyes {distance} away for {duration}."
            ],
            completionTemplates: [
                "All rested. Welcome back!",
                "Soft eyes unlocked — ready when you are.",
                "Nice breather! Enjoy the focus."
            ]
        ),
        ReminderTone(
            id: .playful,
            displayName: "Playful",
            description: "Lighthearted reminders with a wink.",
            promptTemplates: [
                "Plot twist: there's a world {distance} past your monitor! {duration} peek?",
                "Your pixels will wait — go admire something {distance} away for {duration}.",
                "Side quest unlocked: spot something {distance} away for {duration}!"
            ],
            completionTemplates: [
                "Quest complete! +10 crisp vision.",
                "Boom — sparkling fresh eyes!",
                "High five! Back to building cool stuff."
            ]
        ),
        ReminderTone(
            id: .coach,
            displayName: "Coach",
            description: "Clear, crisp check-ins to stay sharp.",
            promptTemplates: [
                "Focus block hit. Look {distance} away, drop your shoulders, hit Play ({duration}).",
                "Quick reset: lock gaze {distance} out for {duration}.",
                "Eyes up — {duration} at {distance}. Keep your endurance high."
            ],
            completionTemplates: [
                "Clean reset. Back in the zone.",
                "Break done. Eyes sharp, let's ship.",
                "Strong habit. Next 20-minute block starts now."
            ]
        ),
        ReminderTone(
            id: .minimal,
            displayName: "Minimal",
            description: "Short and quiet, zero extra words.",
            promptTemplates: [
                "Look afar · {distance} · {duration}",
                "Eye break · {duration}",
                "Rest eyes · {distance}"
            ],
            completionTemplates: [
                "Done.",
                "Refreshed.",
                "Back to work."
            ]
        )
    ]

    public static func tone(for id: ToneID) -> ReminderTone {
        all.first { $0.id == id } ?? all[0]
    }
}
