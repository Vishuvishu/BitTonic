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
    private var ambientPlayer: AVAudioPlayer?
    private let speechSynthesizer = AVSpeechSynthesizer()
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

    // MARK: - Continuous Break Ambient Sound

    /// Plays a gentle, seamlessly looping ambient pad during the 20-second eye break.
    public func startBreakAmbient(volume: Double) {
        let clampedVolume = Float(min(max(volume, 0.0), 1.0))
        guard clampedVolume > 0.001 else {
            stopBreakAmbient()
            return
        }

        if let existing = ambientPlayer, existing.isPlaying {
            existing.setVolume(clampedVolume * 0.45, fadeDuration: 0.2)
            return
        }

        guard let wavData = Self.synthesizeAmbientLoopWAV(),
              let player = try? AVAudioPlayer(data: wavData, fileTypeHint: AVFileType.wav.rawValue) else {
            return
        }

        player.numberOfLoops = -1
        player.volume = 0.0
        player.prepareToPlay()
        player.play()
        player.setVolume(clampedVolume * 0.45, fadeDuration: 0.8)
        ambientPlayer = player
    }

    /// Smoothly fades out and stops the break ambient sound.
    public func stopBreakAmbient() {
        guard let player = ambientPlayer else { return }
        ambientPlayer = nil
        player.setVolume(0.0, fadeDuration: 0.3)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            player.stop()
        }
    }

    // MARK: - Local Speech Synthesis (macOS Built-in Voice)

    /// Speaks the eye-break reminder aloud using macOS's offline AVSpeechSynthesizer.
    public func speak(_ text: String, volume: Double) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let clampedVolume = Float(min(max(volume, 0.0), 1.0))
        guard !trimmed.isEmpty, clampedVolume > 0.001 else { return }

        let spoken = trimmed
            .replacingOccurrences(of: "·", with: ",")
            .replacingOccurrences(of: "20 ft", with: "20 feet")
            .replacingOccurrences(of: "6 m", with: "6 meters")
            .replacingOccurrences(of: #"(\d+)s\b"#, with: "$1 seconds", options: .regularExpression)

        stopSpeaking()
        let utterance = AVSpeechUtterance(string: spoken)
        utterance.volume = clampedVolume
        utterance.rate = 0.47
        utterance.pitchMultiplier = 1.02
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            ?? AVSpeechSynthesisVoice(language: Locale.current.identifier)
        speechSynthesizer.speak(utterance)
    }

    public func stopSpeaking() {
        if speechSynthesizer.isSpeaking || speechSynthesizer.isPaused {
            speechSynthesizer.stopSpeaking(at: .immediate)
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

    /// Generates a seamless 6-second warm harmonic breathing pad for continuous break playback.
    private static func synthesizeAmbientLoopWAV() -> Data? {
        let sampleRate = 44_100
        let durationSeconds = 6.0
        let totalSamples = Int(durationSeconds * Double(sampleRate))

        // Soft Cmaj7-ish harmonic drone with integer cycles over 6s for a click-free loop.
        let tones: [(freq: Double, amp: Double, breathCycles: Double)] = [
            (174.0, 0.22, 1.0), // calm root
            (261.0, 0.14, 1.0), // gentle fifth
            (329.0, 0.08, 2.0), // warm shimmer
            (392.0, 0.05, 1.0)  // airy top
        ]

        var pcm = [Int16](repeating: 0, count: totalSamples)
        for i in 0..<totalSamples {
            let t = Double(i) / Double(sampleRate)
            var sample = 0.0
            for tone in tones {
                let lfo = 0.65 + 0.35 * sin(2.0 * .pi * (tone.breathCycles / durationSeconds) * t)
                sample += sin(2.0 * .pi * tone.freq * t) * tone.amp * lfo
            }
            // Subtle gentle pulse chime every 3 seconds
            let local = t.truncatingRemainder(dividingBy: 3.0)
            let pingEnv = exp(-3.2 * local) * min(1.0, local / 0.03)
            sample += sin(2.0 * .pi * 523.0 * local) * 0.09 * pingEnv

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
