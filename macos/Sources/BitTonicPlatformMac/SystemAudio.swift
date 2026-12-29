import AudioToolbox
import BitTonicCore
import CoreAudio
import Foundation

public final class SystemAudio {
    public init() {}

    public func adjustVolume(delta: Double) -> ControlResult<Double> {
        guard let deviceID = defaultOutputDeviceID() else {
            return .unavailable
        }
        guard let current = readVolume(deviceID: deviceID) else {
            return .unsupported
        }
        let target = Float32(min(max(Double(current) + delta, 0.0), 1.0))
        guard writeVolume(target, deviceID: deviceID) else {
            return .failed("Failed to set system volume")
        }
        if target > 0.001, isMuted(deviceID: deviceID) == true {
            _ = writeMute(false, deviceID: deviceID)
        }
        return .success(Double(target))
    }

    public func toggleMute() -> ControlResult<Bool> {
        guard let deviceID = defaultOutputDeviceID() else {
            return .unavailable
        }
        guard let muted = isMuted(deviceID: deviceID) else {
            return .unsupported
        }
        let next = !muted
        guard writeMute(next, deviceID: deviceID) else {
            return .failed("Failed to toggle mute")
        }
        return .success(next)
    }

    private func defaultOutputDeviceID() -> AudioDeviceID? {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        guard status == noErr, deviceID != kAudioObjectUnknown else {
            return nil
        }
        return deviceID
    }

    private func readVolume(deviceID: AudioDeviceID) -> Float32? {
        var volume: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &volume)
        return status == noErr ? volume : nil
    }

    private func writeVolume(_ value: Float32, deviceID: AudioDeviceID) -> Bool {
        var volume = value
        let size = UInt32(MemoryLayout<Float32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        return AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &volume) == noErr
    }

    private func isMuted(deviceID: AudioDeviceID) -> Bool? {
        var mute: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(deviceID, &address) else { return nil }
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &mute)
        return status == noErr ? (mute != 0) : nil
    }

    private func writeMute(_ muted: Bool, deviceID: AudioDeviceID) -> Bool {
        var value: UInt32 = muted ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        return AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &value) == noErr
    }
}
