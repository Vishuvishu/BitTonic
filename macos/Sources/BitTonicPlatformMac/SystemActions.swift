import AppKit
import BitTonicCore
import CoreGraphics
import Foundation

private typealias SACLockScreenImmediateFn = @convention(c) () -> Int32

public final class MacSystemControlProvider: SystemControlProviderProtocol {
    private let brightness = DisplayBrightness()
    private let audio = SystemAudio()

    public init() {}

    public func adjustBrightness(delta: Double) -> ControlResult<Double> {
        brightness.adjustBrightness(delta: delta)
    }

    public func adjustVolume(delta: Double) -> ControlResult<Double> {
        audio.adjustVolume(delta: delta)
    }

    public func toggleMute() -> ControlResult<Bool> {
        audio.toggleMute()
    }

    public func mediaPlayPause() -> ControlResult<Void> {
        // NX_KEYTYPE_PLAY = 16
        let keyCode: Int32 = 16
        postMediaKey(keyCode, down: true)
        postMediaKey(keyCode, down: false)
        return .success(())
    }

    public func lockScreen() -> ControlResult<Void> {
        let loginPath = "/System/Library/PrivateFrameworks/login.framework/login"
        if let handle = dlopen(loginPath, RTLD_LAZY),
           let sym = dlsym(handle, "SACLockScreenImmediate") {
            let fn = unsafeBitCast(sym, to: SACLockScreenImmediateFn.self)
            _ = fn()
            return .success(())
        }

        // Safe fallback: put display to sleep.
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        task.arguments = ["displaysleepnow"]
        do {
            try task.run()
            return .success(())
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    private func postMediaKey(_ key: Int32, down: Bool) {
        let flags = NSEvent.ModifierFlags(rawValue: down ? 0x0A00 : 0x0B00)
        let data1 = Int((key << 16) | (down ? 0x0A00 : 0x0B00))
        guard let event = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: flags,
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: data1,
            data2: -1
        ) else { return }
        event.cgEvent?.post(tap: .cghidEventTap)
    }
}
