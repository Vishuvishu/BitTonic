import AppKit
import AVFoundation
import BitTonicCore
import Foundation

public final class SoundPlayer: SoundPlayerProviderProtocol {
    public let availableSounds: [SoundDescriptor] = [
        SoundDescriptor(id: "chime_soft", displayName: "Soft Chime"),
        SoundDescriptor(id: "chime_bell", displayName: "Calm Bell"),
        SoundDescriptor(id: "chime_sparkle", displayName: "Sparkle"),
        SoundDescriptor(id: "chime_minimal", displayName: "Minimal Ping")
    ]

    private var activePlayer: AVAudioPlayer?
    private let resourceBundle: Bundle

    public init(resourceBundle: Bundle = .main) {
        self.resourceBundle = resourceBundle
    }

    public func play(soundId: String, volume: Double) {
        let clampedVolume = Float(min(max(volume, 0.0), 1.0))
        guard clampedVolume > 0.001 else { return }

        // Prefer bundled .caf / .m4a / .wav audio files if present.
        if let url = findBundledSound(id: soundId),
           let player = try? AVAudioPlayer(contentsOf: url) {
            player.volume = clampedVolume
            player.prepareToPlay()
            player.play()
            activePlayer = player
            return
        }

        // Synthesize lightweight chime offline so sounds work out-of-the-box with zero binary downloads.
        if let wavData = Self.synthesizeChimeWAV(for: soundId),
           let player = try? AVAudioPlayer(data: wavData, fileTypeHint: AVFileType.wav.rawValue) {
            player.volume = clampedVolume
            player.prepareToPlay()
            player.play()
            activePlayer = player
            return
        }

        // Final graceful fallback to macOS system sound.
        if let fallback = NSSound(named: NSSound.Name("Glass")) {
            fallback.volume = clampedVolume
            fallback.play()
        }
    }

    private func findBundledSound(id: String) -> URL? {
        let extensions = ["caf", "m4a", "wav"]
        for ext in extensions {
            if let url = resourceBundle.url(forResource: id, withExtension: ext, subdirectory: "Sounds") {
                return url
            }
            if let url = resourceBundle.url(forResource: id, withExtension: ext, subdirectory: "Resources/Sounds") {
                return url
            }
            if let url = resourceBundle.url(forResource: id, withExtension: ext) {
                return url
            }
        }
        return nil
    }

    private struct Note {
        let frequency: Double
        let start: Double
        let duration: Double
        let gain: Double
    }

    private static func synthesizeChimeWAV(for soundId: String) -> Data? {
        let notes: [Note]
        switch soundId {
        case "chime_soft":
            notes = [
                Note(frequency: 523.25, start: 0.00, duration: 0.45, gain: 0.35),
                Note(frequency: 659.25, start: 0.14, duration: 0.55, gain: 0.30)
            ]
        case "chime_bell":
            notes = [
                Note(frequency: 440.00, start: 0.00, duration: 0.90, gain: 0.32),
                Note(frequency: 880.00, start: 0.00, duration: 0.55, gain: 0.10)
            ]
        case "chime_sparkle":
            notes = [
                Note(frequency: 659.25, start: 0.00, duration: 0.25, gain: 0.24),
                Note(frequency: 783.99, start: 0.09, duration: 0.28, gain: 0.24),
                Note(frequency: 1046.50, start: 0.18, duration: 0.45, gain: 0.28)
            ]
        case "chime_minimal":
            notes = [
                Note(frequency: 587.33, start: 0.00, duration: 0.35, gain: 0.26)
            ]
        default:
            return nil
        }

        let sampleRate = 44_100
        let totalDuration = notes.map { $0.start + $0.duration }.max() ?? 0.6
        let totalSamples = Int(totalDuration * Double(sampleRate))
        guard totalSamples > 0 else { return nil }

        var pcm = [Int16](repeating: 0, count: totalSamples)
        for i in 0..<totalSamples {
            let t = Double(i) / Double(sampleRate)
            var sample = 0.0
            for note in notes {
                let local = t - note.start
                if local >= 0 && local < note.duration {
                    let attack = min(1.0, local / 0.012)
                    let decay = exp(-4.8 * (local / note.duration))
                    let env = attack * decay
                    sample += sin(2.0 * .pi * note.frequency * local) * note.gain * env
                }
            }
            let clamped = max(-1.0, min(1.0, sample))
            pcm[i] = Int16(clamped * Double(Int16.max))
        }

        return encodeWAV(samples: pcm, sampleRate: sampleRate)
    }

    private static func encodeWAV(samples: [Int16], sampleRate: Int) -> Data {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate) * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign = numChannels * (bitsPerSample / 8)
        let dataSize = UInt32(samples.count * MemoryLayout<Int16>.size)
        let chunkSize = 36 + dataSize

        var data = Data()
        data.reserveCapacity(Int(44 + dataSize))

        func appendUInt32(_ value: UInt32) {
            var le = value.littleEndian
            data.append(contentsOf: withUnsafeBytes(of: &le) { Array($0) })
        }

        func appendUInt16(_ value: UInt16) {
            var le = value.littleEndian
            data.append(contentsOf: withUnsafeBytes(of: &le) { Array($0) })
        }

        data.append(contentsOf: "RIFF".utf8)
        appendUInt32(chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendUInt32(16)
        appendUInt16(1) // PCM
        appendUInt16(numChannels)
        appendUInt32(UInt32(sampleRate))
        appendUInt32(byteRate)
        appendUInt16(blockAlign)
        appendUInt16(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendUInt32(dataSize)

        samples.withUnsafeBytes { rawBuffer in
            data.append(contentsOf: rawBuffer)
        }

        return data
    }
}
