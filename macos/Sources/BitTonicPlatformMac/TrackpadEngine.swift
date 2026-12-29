import BitTonicCore
import CoreGraphics
import Foundation

// MARK: - Isolated MultitouchSupport dynamic loader
//
// Loaded dynamically via dlopen/dlsym so the SwiftPM package never links against private
// frameworks directly and fails gracefully on macOS versions or desktops without a trackpad.

private struct MTPoint {
    var x: Float
    var y: Float
}

private struct MTVector {
    var position: MTPoint
    var velocity: MTPoint
}

private struct MTTouch {
    var frame: Int32
    var timestamp: Double
    var identifier: Int32
    var state: Int32
    var fingerID: Int32
    var handID: Int32
    var normalizedVector: MTVector
    var size: Float
    var zero1: Int32
    var angle: Float
    var majorAxis: Float
    var minorAxis: Float
    var absoluteVector: MTVector
    var zero2: Int32
    var zero3: Int32
    var zDensity: Float
}

private typealias MTDeviceRef = UnsafeMutableRawPointer
private typealias MTContactCallback = @convention(c) (MTDeviceRef?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
private typealias MTDeviceCreateListFn = @convention(c) () -> Unmanaged<CFArray>?
private typealias MTRegisterContactFrameCallbackFn = @convention(c) (MTDeviceRef?, MTContactCallback?) -> Void
private typealias MTDeviceStartFn = @convention(c) (MTDeviceRef?, Int32) -> Void
private typealias MTDeviceStopFn = @convention(c) (MTDeviceRef?) -> Void
private typealias MTUnregisterContactFrameCallbackFn = @convention(c) (MTDeviceRef?, MTContactCallback?) -> Void

private final class MultitouchBridge {
    static let shared = MultitouchBridge()

    private let handle: UnsafeMutableRawPointer?
    private let createList: MTDeviceCreateListFn?
    private let registerCallback: MTRegisterContactFrameCallbackFn?
    private let unregisterCallback: MTUnregisterContactFrameCallbackFn?
    private let startDevice: MTDeviceStartFn?
    private let stopDevice: MTDeviceStopFn?

    var onTouchFrame: ((TouchFrame) -> Void)?
    private var devices: [MTDeviceRef] = []
    private var registeredCallback: MTContactCallback?

    private init() {
        let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
        handle = dlopen(path, RTLD_LAZY)
        if let handle {
            createList = unsafeBitCast(dlsym(handle, "MTDeviceCreateList"), to: MTDeviceCreateListFn?.self)
            registerCallback = unsafeBitCast(dlsym(handle, "MTRegisterContactFrameCallback"), to: MTRegisterContactFrameCallbackFn?.self)
            unregisterCallback = unsafeBitCast(dlsym(handle, "MTUnregisterContactFrameCallback"), to: MTUnregisterContactFrameCallbackFn?.self)
            startDevice = unsafeBitCast(dlsym(handle, "MTDeviceStart"), to: MTDeviceStartFn?.self)
            stopDevice = unsafeBitCast(dlsym(handle, "MTDeviceStop"), to: MTDeviceStopFn?.self)
        } else {
            createList = nil
            registerCallback = nil
            unregisterCallback = nil
            startDevice = nil
            stopDevice = nil
        }
    }

    var isAvailable: Bool {
        guard let createList, let array = createList()?.takeRetainedValue() else {
            return false
        }
        return CFArrayGetCount(array) > 0
    }

    func start(onTouchFrame: @escaping (TouchFrame) -> Void) -> Bool {
        guard let createList,
              let registerCallback,
              let startDevice,
              let cfArray = createList()?.takeRetainedValue() else {
            return false
        }

        stop()
        self.onTouchFrame = onTouchFrame

        let count = CFArrayGetCount(cfArray)
        guard count > 0 else { return false }

        let callback: MTContactCallback = { _, rawTouches, count, timestamp, _ in
            guard let rawTouches, count >= 0 else { return 0 }
            let touches = rawTouches.assumingMemoryBound(to: MTTouch.self)
            var contacts: [TouchContact] = []
            contacts.reserveCapacity(Int(count))

            for i in 0..<Int(count) {
                let touch = touches[i]
                let phase: TouchPhase
                switch touch.state {
                case 1, 2, 3:
                    phase = .began
                case 4:
                    phase = .moved
                case 5, 6, 7:
                    phase = .ended
                default:
                    phase = .cancelled
                }

                contacts.append(
                    TouchContact(
                        id: Int(touch.identifier),
                        normalizedX: Double(touch.normalizedVector.position.x),
                        normalizedY: Double(touch.normalizedVector.position.y),
                        phase: phase,
                        majorAxis: Double(touch.majorAxis)
                    )
                )
            }

            let frame = TouchFrame(timestamp: timestamp, contacts: contacts)
            DispatchQueue.main.async {
                MultitouchBridge.shared.onTouchFrame?(frame)
            }
            return 0
        }

        self.registeredCallback = callback
        for index in 0..<count {
            if let ptr = CFArrayGetValueAtIndex(cfArray, index) {
                let device = UnsafeMutableRawPointer(mutating: ptr)
                devices.append(device)
                registerCallback(device, callback)
                startDevice(device, 0)
            }
        }
        return !devices.isEmpty
    }

    func stop() {
        for device in devices {
            if let registeredCallback {
                unregisterCallback?(device, registeredCallback)
            }
            stopDevice?(device)
        }
        devices.removeAll()
        registeredCallback = nil
        onTouchFrame = nil
    }
}

public enum TrackpadEngineError: Error {
    case hardwareUnavailable
    case permissionsMissing
}

public final class TrackpadEngine: TrackpadInputProviderProtocol {
    private let modifierMonitor = ModifierMonitor()
    private let permissions: PermissionsProviderProtocol
    private var isRunning = false

    public init(permissions: PermissionsProviderProtocol = PermissionsManager()) {
        self.permissions = permissions
    }

    deinit {
        stop()
    }

    public var isHardwareAvailable: Bool {
        MultitouchBridge.shared.isAvailable
    }

    public var hasRequiredPermissions: Bool {
        permissions.inputMonitoringStatus() == .granted
    }

    public func start(
        onTouchFrame: @escaping (TouchFrame) -> Void,
        onModifierChange: @escaping (Set<ModifierKey>) -> Void
    ) throws {
        stop()

        guard isHardwareAvailable else {
            throw TrackpadEngineError.hardwareUnavailable
        }

        modifierMonitor.start(
            onModifierChange: onModifierChange,
            onTypingCollision: {
                onModifierChange([])
            }
        )

        let started = MultitouchBridge.shared.start(onTouchFrame: onTouchFrame)
        guard started else {
            modifierMonitor.stop()
            throw TrackpadEngineError.hardwareUnavailable
        }
        isRunning = true
    }

    public func stop() {
        modifierMonitor.stop()
        if isRunning {
            MultitouchBridge.shared.stop()
            isRunning = false
        }
    }
}
