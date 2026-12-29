import XCTest
@testable import BitTonicCore

final class RegistryTests: XCTestCase {
    func testAllFiveMascotsPresentWithValidMetadata() {
        let ids = MascotRegistry.all.map(\.id)
        XCTAssertEqual(ids, [.pip, .nori, .kibo, .pebble, .sprite])

        for mascot in MascotRegistry.all {
            XCTAssertFalse(mascot.displayName.isEmpty)
            XCTAssertFalse(mascot.tagline.isEmpty)
            XCTAssertFalse(mascot.defaultSoundId.isEmpty)
            XCTAssertTrue(mascot.accentColorHex.hasPrefix("#"))
            XCTAssertEqual(Set(mascot.supportedStates), Set(MascotVisualState.allCases))
        }
    }

    func testAllFourTonesHaveNonEmptyTemplates() {
        let ids = ToneRegistry.all.map(\.id)
        XCTAssertEqual(ids, [.gentle, .playful, .coach, .minimal])

        for tone in ToneRegistry.all {
            XCTAssertFalse(tone.displayName.isEmpty)
            XCTAssertFalse(tone.promptTemplates.isEmpty)
            XCTAssertFalse(tone.completionTemplates.isEmpty)
        }
    }

    func testTemplateTokenSubstitutionForFeetAndMeters() {
        let gentle = ToneRegistry.tone(for: .gentle)
        let feetPrompt = gentle.renderPrompt(index: 0, distanceUnit: .feet, durationSeconds: 20)
        XCTAssertTrue(feetPrompt.contains("20 ft"))
        XCTAssertTrue(feetPrompt.contains("20s"))
        XCTAssertFalse(feetPrompt.contains("{distance}"))
        XCTAssertFalse(feetPrompt.contains("{duration}"))

        let meterPrompt = gentle.renderPrompt(index: 0, distanceUnit: .meters, durationSeconds: 30)
        XCTAssertTrue(meterPrompt.contains("6 m"))
        XCTAssertTrue(meterPrompt.contains("30s"))
    }

    func testAllTonePromptsClearlyMentionDistanceAndFarGaze() {
        for tone in ToneRegistry.all {
            for index in 0..<tone.promptTemplates.count {
                let feetText = tone.renderPrompt(index: index, distanceUnit: .feet, durationSeconds: 20)
                XCTAssertTrue(feetText.contains("20 ft"), "\(tone.id) template \(index) missing 20 ft")
                XCTAssertTrue(feetText.lowercased().contains("far"), "\(tone.id) template \(index) missing 'far'")

                let meterText = tone.renderPrompt(index: index, distanceUnit: .meters, durationSeconds: 20)
                XCTAssertTrue(meterText.contains("6 m"), "\(tone.id) template \(index) missing 6 m")
            }
        }
    }
}
