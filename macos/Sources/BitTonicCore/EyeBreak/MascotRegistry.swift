import Foundation

public struct MascotProfile: Identifiable, Equatable, Sendable {
    public let id: MascotID
    public let displayName: String
    public let tagline: String
    public let vibe: String
    public let defaultSoundId: String
    public let accentColorHex: String
    public let supportedStates: [MascotVisualState]

    public init(
        id: MascotID,
        displayName: String,
        tagline: String,
        vibe: String,
        defaultSoundId: String,
        accentColorHex: String,
        supportedStates: [MascotVisualState] = MascotVisualState.allCases
    ) {
        self.id = id
        self.displayName = displayName
        self.tagline = tagline
        self.vibe = vibe
        self.defaultSoundId = defaultSoundId
        self.accentColorHex = accentColorHex
        self.supportedStates = supportedStates
    }
}

public enum MascotRegistry {
    public static let all: [MascotProfile] = [
        MascotProfile(
            id: .pip,
            displayName: "Pip",
            tagline: "Tiny sprout-bird who bounces happily through every 20s break.",
            vibe: "Tiny & cheerful",
            defaultSoundId: "chime_soft",
            accentColorHex: "#34C759"
        ),
        MascotProfile(
            id: .nori,
            displayName: "Nori",
            tagline: "Cozy teacup cloud for calm, mindful eye rests.",
            vibe: "Cozy & calm",
            defaultSoundId: "chime_bell",
            accentColorHex: "#5AC8FA"
        ),
        MascotProfile(
            id: .kibo,
            displayName: "Kibo",
            tagline: "Cheeky little bot sidekick who cheers when you hit zero.",
            vibe: "Playful & witty",
            defaultSoundId: "chime_sparkle",
            accentColorHex: "#FF9F0A"
        ),
        MascotProfile(
            id: .pebble,
            displayName: "Pebble",
            tagline: "Smooth zen stone buddy for distraction-free focus sessions.",
            vibe: "Minimal & grounded",
            defaultSoundId: "chime_minimal",
            accentColorHex: "#8E8E93"
        ),
        MascotProfile(
            id: .sprite,
            displayName: "Sprite",
            tagline: "Sparkly pixel star that pulses gently around the top bar.",
            vibe: "Sparkly & lively",
            defaultSoundId: "chime_sparkle",
            accentColorHex: "#AF52DE"
        )
    ]

    public static func profile(for id: MascotID) -> MascotProfile {
        all.first { $0.id == id } ?? all[0]
    }
}
