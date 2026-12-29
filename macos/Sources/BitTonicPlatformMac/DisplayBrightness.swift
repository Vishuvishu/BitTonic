import BitTonicCore
import CoreGraphics
import Foundation

// Dynamically resolves DisplayServices private symbols when available so builds never fail
// on any SDK and external displays without native brightness control return `.unsupported`.

private typealias DisplayServicesGetBrightnessFn = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
private typealias DisplayServicesSetBrightnessFn = @convention(c) (CGDirectDisplayID, Float) -> Int32

public final class DisplayBrightness {
    private let getBrightnessFn: DisplayServicesGetBrightnessFn?
    private let setBrightnessFn: DisplayServicesSetBrightnessFn?

    public init() {
        let path = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"
        if let handle = dlopen(path, RTLD_LAZY) {
            getBrightnessFn = unsafeBitCast(dlsym(handle, "DisplayServicesGetBrightness"), to: DisplayServicesGetBrightnessFn?.self)
            setBrightnessFn = unsafeBitCast(dlsym(handle, "DisplayServicesSetBrightness"), to: DisplayServicesSetBrightnessFn?.self)
        } else {
            getBrightnessFn = nil
            setBrightnessFn = nil
        }
    }

    public func currentBrightness(displayID: CGDirectDisplayID = CGMainDisplayID()) -> ControlResult<Double> {
        guard let getBrightnessFn else {
            return .unsupported
        }
        var value: Float = 0
        let status = getBrightnessFn(displayID, &value)
        guard status == 0 else {
            return .unsupported
        }
        return .success(Double(min(max(value, 0.0), 1.0)))
    }

    public func adjustBrightness(delta: Double, displayID: CGDirectDisplayID = CGMainDisplayID()) -> ControlResult<Double> {
        guard let getBrightnessFn, let setBrightnessFn else {
            return .unsupported
        }
        var current: Float = 0
        guard getBrightnessFn(displayID, &current) == 0 else {
            return .unsupported
        }

        let target = Float(min(max(Double(current) + delta, 0.0), 1.0))
        guard setBrightnessFn(displayID, target) == 0 else {
            return .unsupported
        }
        return .success(Double(target))
    }
}
