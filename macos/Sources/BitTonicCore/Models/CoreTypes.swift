import Foundation

public enum MascotID: String, Codable, CaseIterable, Identifiable, Sendable {
    case pip
    case nori
    case kibo
    case pebble
    case sprite

    public var id: String { rawValue }
}

public enum ToneID: String, Codable, CaseIterable, Identifiable, Sendable {
    case gentle
    case playful
    case coach
    case minimal

    public var id: String { rawValue }
}

public enum MascotVisualState: String, Codable, CaseIterable, Sendable {
    case idle
    case prompt
    case active
    case celebrate
}

public enum DistanceUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case feet
    case meters

    public var id: String { rawValue }

    public var displayLabel: String {
        switch self {
        case .feet: return "20 ft (Feet)"
        case .meters: return "6 m (Meters)"
        }
    }

    public var formattedDistance: String {
        switch self {
        case .feet: return "20 ft"
        case .meters: return "6 m"
        }
    }
}

public enum ModifierKey: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case command
    case option
    case control
    case shift

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .command: return "Cmd"
        case .option: return "Option"
        case .control: return "Control"
        case .shift: return "Shift"
        }
    }

    public var symbol: String {
        switch self {
        case .command: return "⌘"
        case .option: return "⌥"
        case .control: return "⌃"
        case .shift: return "⇧"
        }
    }
}

public enum GestureTrigger: String, Codable, CaseIterable, Identifiable, Sendable {
    case leftEdgeSwipe
    case rightEdgeSwipe
    case topEdgeSwipe
    case bottomEdgeSwipe
    case leftEdgeDoubleTap
    case rightEdgeDoubleTap
    case topEdgeDoubleTap
    case bottomEdgeDoubleTap
    case centerDoubleTap

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .leftEdgeSwipe: return "Left Edge Swipe"
        case .rightEdgeSwipe: return "Right Edge Swipe"
        case .topEdgeSwipe: return "Top Edge Swipe"
        case .bottomEdgeSwipe: return "Bottom Edge Swipe"
        case .leftEdgeDoubleTap: return "Left Edge Double-Tap"
        case .rightEdgeDoubleTap: return "Right Edge Double-Tap"
        case .topEdgeDoubleTap: return "Top Edge Double-Tap"
        case .bottomEdgeDoubleTap: return "Bottom Edge Double-Tap"
        case .centerDoubleTap: return "Center Double-Tap"
        }
    }

    public var isVerticalEdgeSwipe: Bool {
        self == .leftEdgeSwipe || self == .rightEdgeSwipe
    }

    public var isHorizontalEdgeSwipe: Bool {
        self == .topEdgeSwipe || self == .bottomEdgeSwipe
    }
}

public enum TrackpadAction: String, Codable, CaseIterable, Identifiable, Sendable {
    case adjustBrightness
    case adjustVolume
    case customSwipe
    case toggleMute
    case mediaPlayPause
    case startEyeBreakNow
    case toggleEyeBreakPause
    case lockScreen
    case none

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .adjustBrightness: return "Adjust Brightness"
        case .adjustVolume: return "Adjust Volume"
        case .customSwipe: return "Custom Up / Down"
        case .toggleMute: return "Mute / Unmute"
        case .mediaPlayPause: return "Play / Pause Media"
        case .startEyeBreakNow: return "Start Eye Break Now"
        case .toggleEyeBreakPause: return "Pause / Resume Eye Breaks"
        case .lockScreen: return "Lock Screen"
        case .none: return "Do Nothing"
        }
    }

    public var shortLabel: String {
        switch self {
        case .adjustBrightness: return "Brightness"
        case .adjustVolume: return "Volume"
        case .customSwipe: return "Custom ↑/↓"
        case .toggleMute: return "Mute"
        case .mediaPlayPause: return "Play/Pause"
        case .startEyeBreakNow: return "Eye Break"
        case .toggleEyeBreakPause: return "Pause Breaks"
        case .lockScreen: return "Lock"
        case .none: return "Off"
        }
    }

    public var symbolName: String {
        switch self {
        case .adjustBrightness: return "sun.max.fill"
        case .adjustVolume: return "speaker.wave.2.fill"
        case .customSwipe: return "arrow.up.and.down"
        case .toggleMute: return "speaker.slash.fill"
        case .mediaPlayPause: return "playpause.fill"
        case .startEyeBreakNow: return "eye.fill"
        case .toggleEyeBreakPause: return "pause.circle.fill"
        case .lockScreen: return "lock.fill"
        case .none: return "nosign"
        }
    }

    /// Actions suitable for continuous or configurable edge swipe slots.
    public static let edgeSwipeOptions: [TrackpadAction] = [
        .adjustBrightness,
        .adjustVolume,
        .customSwipe,
        .none
    ]

    /// Actions suitable for binding to discrete double-tap or swipe-up/down slots.
    public static let doubleTapOptions: [TrackpadAction] = [
        .toggleMute,
        .mediaPlayPause,
        .startEyeBreakNow,
        .toggleEyeBreakPause,
        .lockScreen,
        .none
    ]
}

public enum EdgeSide: String, Codable, Equatable, Sendable {
    case left
    case right
}

public enum HorizontalEdge: String, Codable, Equatable, Sendable {
    case top
    case bottom
}

public enum TrackpadZone: String, Codable, Equatable, Sendable {
    case left
    case right
    case top
    case bottom
    case center
}

public enum TouchPhase: String, Codable, Equatable, Sendable {
    case began
    case moved
    case ended
    case cancelled
}

public struct TouchContact: Equatable, Sendable {
    public let id: Int
    public let normalizedX: Double
    public let normalizedY: Double
    public let phase: TouchPhase
    public let majorAxis: Double

    public init(
        id: Int,
        normalizedX: Double,
        normalizedY: Double,
        phase: TouchPhase,
        majorAxis: Double = 1.0
    ) {
        self.id = id
        self.normalizedX = normalizedX
        self.normalizedY = normalizedY
        self.phase = phase
        self.majorAxis = majorAxis
    }
}

public struct TouchFrame: Equatable, Sendable {
    public let timestamp: TimeInterval
    public let contacts: [TouchContact]

    public init(timestamp: TimeInterval, contacts: [TouchContact]) {
        self.timestamp = timestamp
        self.contacts = contacts
    }
}

public enum RecognizedGesture: Equatable, Sendable {
    case edgeSwipe(side: EdgeSide, normalizedDeltaY: Double)
    case horizontalEdgeSwipe(edge: HorizontalEdge, normalizedDeltaX: Double)
    case doubleTap(zone: TrackpadZone)
}

public enum MeterKind: String, Codable, Equatable, Sendable {
    case brightness
    case volume
}

public enum PermissionStatus: String, Codable, Equatable, Sendable {
    case granted
    case denied
    case notDetermined
}

public enum RequiredPermission: String, Codable, CaseIterable, Identifiable, Sendable {
    case inputMonitoring
    case accessibility

    public var id: String { rawValue }
}

public enum ControlResult<Value> {
    case success(Value)
    case unsupported
    case unavailable
    case permissionDenied
    case failed(String)
}

extension ControlResult: Equatable where Value: Equatable {}

public struct SoundDescriptor: Identifiable, Equatable, Sendable {
    public let id: String
    public let displayName: String

    public init(id: String, displayName: String) {
        self.id = id
        self.displayName = displayName
    }
}
