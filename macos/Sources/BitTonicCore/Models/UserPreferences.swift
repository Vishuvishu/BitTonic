import Foundation

public struct UserPreferences: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var onboardingCompleted: Bool
    public var selectedMascotId: MascotID
    public var selectedToneId: ToneID
    public var launchAtLogin: Bool
    public var eyeBreak: EyeBreakConfig
    public var trackpad: TrackpadConfig

    public init(
        schemaVersion: Int = UserPreferences.currentSchemaVersion,
        onboardingCompleted: Bool = false,
        selectedMascotId: MascotID = .pip,
        selectedToneId: ToneID = .gentle,
        launchAtLogin: Bool = false,
        eyeBreak: EyeBreakConfig = EyeBreakConfig(),
        trackpad: TrackpadConfig = TrackpadConfig()
    ) {
        self.schemaVersion = schemaVersion
        self.onboardingCompleted = onboardingCompleted
        self.selectedMascotId = selectedMascotId
        self.selectedToneId = selectedToneId
        self.launchAtLogin = launchAtLogin
        self.eyeBreak = eyeBreak
        self.trackpad = trackpad
    }

    public static let `default` = UserPreferences()

    public func clamped() -> UserPreferences {
        var copy = self
        copy.schemaVersion = max(1, copy.schemaVersion)
        copy.eyeBreak = copy.eyeBreak.clamped()
        copy.trackpad = copy.trackpad.clamped()
        return copy
    }
}

public struct EyeBreakConfig: Codable, Equatable, Sendable {
    public static let workIntervalRange = 60...7200
    public static let breakDurationRange = 5...120
    public static let idleResetRange = 30...1800
    public static let snoozeDurationRange = 60...900
    public static let soundVolumeRange = 0.0...1.0

    public var enabled: Bool
    public var workIntervalSeconds: Int
    public var breakDurationSeconds: Int
    public var idleResetSeconds: Int
    public var snoozeDurationSeconds: Int
    public var distanceUnit: DistanceUnit
    public var soundEnabled: Bool
    public var soundId: String
    public var soundVolume: Double
    public var breakAmbientSoundEnabled: Bool
    public var speakReminderEnabled: Bool
    public var pauseDuringFullScreen: Bool

    public init(
        enabled: Bool = true,
        workIntervalSeconds: Int = 1200,
        breakDurationSeconds: Int = 20,
        idleResetSeconds: Int = 300,
        snoozeDurationSeconds: Int = 180,
        distanceUnit: DistanceUnit = .feet,
        soundEnabled: Bool = true,
        soundId: String = "chime_soft",
        soundVolume: Double = 0.7,
        breakAmbientSoundEnabled: Bool = true,
        speakReminderEnabled: Bool = true,
        pauseDuringFullScreen: Bool = true
    ) {
        self.enabled = enabled
        self.workIntervalSeconds = workIntervalSeconds
        self.breakDurationSeconds = breakDurationSeconds
        self.idleResetSeconds = idleResetSeconds
        self.snoozeDurationSeconds = snoozeDurationSeconds
        self.distanceUnit = distanceUnit
        self.soundEnabled = soundEnabled
        self.soundId = soundId
        self.soundVolume = soundVolume
        self.breakAmbientSoundEnabled = breakAmbientSoundEnabled
        self.speakReminderEnabled = speakReminderEnabled
        self.pauseDuringFullScreen = pauseDuringFullScreen
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try container.decode(Bool.self, forKey: .enabled)
        workIntervalSeconds = try container.decode(Int.self, forKey: .workIntervalSeconds)
        breakDurationSeconds = try container.decode(Int.self, forKey: .breakDurationSeconds)
        idleResetSeconds = try container.decode(Int.self, forKey: .idleResetSeconds)
        snoozeDurationSeconds = try container.decode(Int.self, forKey: .snoozeDurationSeconds)
        distanceUnit = try container.decode(DistanceUnit.self, forKey: .distanceUnit)
        soundEnabled = try container.decode(Bool.self, forKey: .soundEnabled)
        soundId = try container.decode(String.self, forKey: .soundId)
        soundVolume = try container.decode(Double.self, forKey: .soundVolume)
        breakAmbientSoundEnabled = try container.decodeIfPresent(Bool.self, forKey: .breakAmbientSoundEnabled) ?? true
        speakReminderEnabled = try container.decodeIfPresent(Bool.self, forKey: .speakReminderEnabled) ?? true
        pauseDuringFullScreen = try container.decode(Bool.self, forKey: .pauseDuringFullScreen)
    }

    public func clamped() -> EyeBreakConfig {
        EyeBreakConfig(
            enabled: enabled,
            workIntervalSeconds: min(max(workIntervalSeconds, Self.workIntervalRange.lowerBound), Self.workIntervalRange.upperBound),
            breakDurationSeconds: min(max(breakDurationSeconds, Self.breakDurationRange.lowerBound), Self.breakDurationRange.upperBound),
            idleResetSeconds: min(max(idleResetSeconds, Self.idleResetRange.lowerBound), Self.idleResetRange.upperBound),
            snoozeDurationSeconds: min(max(snoozeDurationSeconds, Self.snoozeDurationRange.lowerBound), Self.snoozeDurationRange.upperBound),
            distanceUnit: distanceUnit,
            soundEnabled: soundEnabled,
            soundId: soundId.isEmpty ? "chime_soft" : soundId,
            soundVolume: min(max(soundVolume, Self.soundVolumeRange.lowerBound), Self.soundVolumeRange.upperBound),
            breakAmbientSoundEnabled: breakAmbientSoundEnabled,
            speakReminderEnabled: speakReminderEnabled,
            pauseDuringFullScreen: pauseDuringFullScreen
        )
    }
}

public struct TrackpadConfig: Codable, Equatable, Sendable {
    public static let edgeZoneWidthRange = 0.08...0.30
    public static let swipeSensitivityRange = 0.4...2.5

    public var enabled: Bool
    public var modifierChord: [ModifierKey]
    public var edgeZoneWidth: Double
    public var swipeSensitivity: Double
    public var invertSwipeDirection: Bool
    public var rules: [TrackpadGestureRule]

    public init(
        enabled: Bool = false,
        modifierChord: [ModifierKey] = [.command, .option],
        edgeZoneWidth: Double = 0.18,
        swipeSensitivity: Double = 1.0,
        invertSwipeDirection: Bool = false,
        rules: [TrackpadGestureRule] = TrackpadGestureRule.defaults
    ) {
        self.enabled = enabled
        self.modifierChord = modifierChord
        self.edgeZoneWidth = edgeZoneWidth
        self.swipeSensitivity = swipeSensitivity
        self.invertSwipeDirection = invertSwipeDirection
        self.rules = rules
    }

    public func clamped() -> TrackpadConfig {
        var uniqueChord: [ModifierKey] = []
        for key in modifierChord where !uniqueChord.contains(key) {
            uniqueChord.append(key)
        }
        if uniqueChord.isEmpty {
            uniqueChord = [.command, .option]
        }

        var mergedRules = rules.isEmpty ? TrackpadGestureRule.defaults : rules
        for defaultRule in TrackpadGestureRule.defaults {
            if !mergedRules.contains(where: { $0.trigger == defaultRule.trigger }) {
                mergedRules.append(defaultRule)
            }
        }

        return TrackpadConfig(
            enabled: enabled,
            modifierChord: uniqueChord,
            edgeZoneWidth: min(max(edgeZoneWidth, Self.edgeZoneWidthRange.lowerBound), Self.edgeZoneWidthRange.upperBound),
            swipeSensitivity: min(max(swipeSensitivity, Self.swipeSensitivityRange.lowerBound), Self.swipeSensitivityRange.upperBound),
            invertSwipeDirection: invertSwipeDirection,
            rules: mergedRules
        )
    }

    public func rule(for trigger: GestureTrigger) -> TrackpadGestureRule? {
        rules.first { $0.trigger == trigger }
    }
}

public struct TrackpadGestureRule: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public var enabled: Bool
    public var trigger: GestureTrigger
    public var action: TrackpadAction
    public var customUpAction: TrackpadAction?
    public var customDownAction: TrackpadAction?
    public var customLeftAction: TrackpadAction?
    public var customRightAction: TrackpadAction?

    public init(
        id: String,
        enabled: Bool,
        trigger: GestureTrigger,
        action: TrackpadAction,
        customUpAction: TrackpadAction? = nil,
        customDownAction: TrackpadAction? = nil,
        customLeftAction: TrackpadAction? = nil,
        customRightAction: TrackpadAction? = nil
    ) {
        self.id = id
        self.enabled = enabled
        self.trigger = trigger
        self.action = action
        self.customUpAction = customUpAction
        self.customDownAction = customDownAction
        self.customLeftAction = customLeftAction
        self.customRightAction = customRightAction
    }

    public static let defaults: [TrackpadGestureRule] = [
        TrackpadGestureRule(
            id: "left_brightness",
            enabled: true,
            trigger: .leftEdgeSwipe,
            action: .adjustBrightness,
            customUpAction: .toggleMute,
            customDownAction: .mediaPlayPause
        ),
        TrackpadGestureRule(
            id: "right_volume",
            enabled: true,
            trigger: .rightEdgeSwipe,
            action: .adjustVolume,
            customUpAction: .startEyeBreakNow,
            customDownAction: .toggleEyeBreakPause
        ),
        TrackpadGestureRule(
            id: "top_edge_swipe",
            enabled: false,
            trigger: .topEdgeSwipe,
            action: .customSwipe,
            customLeftAction: .mediaPlayPause,
            customRightAction: .toggleMute
        ),
        TrackpadGestureRule(
            id: "bottom_edge_swipe",
            enabled: false,
            trigger: .bottomEdgeSwipe,
            action: .customSwipe,
            customLeftAction: .toggleEyeBreakPause,
            customRightAction: .startEyeBreakNow
        ),
        TrackpadGestureRule(id: "left_double_tap", enabled: true, trigger: .leftEdgeDoubleTap, action: .toggleMute),
        TrackpadGestureRule(id: "right_double_tap", enabled: true, trigger: .rightEdgeDoubleTap, action: .startEyeBreakNow),
        TrackpadGestureRule(id: "top_double_tap", enabled: false, trigger: .topEdgeDoubleTap, action: .none),
        TrackpadGestureRule(id: "bottom_double_tap", enabled: false, trigger: .bottomEdgeDoubleTap, action: .none),
        TrackpadGestureRule(id: "center_double_tap", enabled: false, trigger: .centerDoubleTap, action: .none)
    ]
}
