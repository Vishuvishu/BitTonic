import SwiftUI
import BitTonicCore

enum EyeRestSection: String, CaseIterable, Identifiable {
    case schedule
    case companion
    case soundAndVoice

    var id: String { rawValue }

    var title: String {
        switch self {
        case .schedule: return "Schedule"
        case .companion: return "Companion"
        case .soundAndVoice: return "Sound & Voice"
        }
    }
}

struct EyeBreakPreferencesView: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var selectedSection: EyeRestSection = .schedule

    var body: some View {
        VStack(spacing: 0) {
            FeatureHeaderView(
                icon: "eye.fill",
                tint: .green,
                title: "Eye Rest",
                subtitle: "20-20-20 break reminders with mascot animations, voice & ambient sound.",
                toggleBinding: Binding(
                    get: { coordinator.preferences.eyeBreak.enabled },
                    set: { value in
                        coordinator.updateEyeBreakConfig { $0.enabled = value }
                    }
                )
            )

            Picker("Section", selection: $selectedSection) {
                ForEach(EyeRestSection.allCases) { section in
                    Text(section.title).tag(section)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 20)
            .padding(.bottom, 10)

            Divider()

            Group {
                switch selectedSection {
                case .schedule:
                    scheduleView
                case .companion:
                    MascotPreferencesView(coordinator: coordinator)
                case .soundAndVoice:
                    soundAndVoiceView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var scheduleView: some View {
        Form {
            Section("Timing") {
                Stepper(
                    "Work interval: \(coordinator.preferences.eyeBreak.workIntervalSeconds / 60) min",
                    value: Binding(
                        get: { coordinator.preferences.eyeBreak.workIntervalSeconds / 60 },
                        set: { minutes in
                            coordinator.updateEyeBreakConfig { $0.workIntervalSeconds = minutes * 60 }
                        }
                    ),
                    in: 1...120
                )

                Stepper(
                    "Break duration: \(coordinator.preferences.eyeBreak.breakDurationSeconds) sec",
                    value: Binding(
                        get: { coordinator.preferences.eyeBreak.breakDurationSeconds },
                        set: { seconds in
                            coordinator.updateEyeBreakConfig { $0.breakDurationSeconds = seconds }
                        }
                    ),
                    in: EyeBreakConfig.breakDurationRange,
                    step: 5
                )

                Stepper(
                    "Idle reset after: \(coordinator.preferences.eyeBreak.idleResetSeconds / 60) min",
                    value: Binding(
                        get: { max(1, coordinator.preferences.eyeBreak.idleResetSeconds / 60) },
                        set: { minutes in
                            coordinator.updateEyeBreakConfig { $0.idleResetSeconds = minutes * 60 }
                        }
                    ),
                    in: 1...30
                )

                Stepper(
                    "Snooze duration: \(coordinator.preferences.eyeBreak.snoozeDurationSeconds / 60) min",
                    value: Binding(
                        get: { coordinator.preferences.eyeBreak.snoozeDurationSeconds / 60 },
                        set: { minutes in
                            coordinator.updateEyeBreakConfig { $0.snoozeDurationSeconds = minutes * 60 }
                        }
                    ),
                    in: 1...15
                )
            }

            Section("Behavior") {
                Picker("Distance hint", selection: Binding(
                    get: { coordinator.preferences.eyeBreak.distanceUnit },
                    set: { unit in
                        coordinator.updateEyeBreakConfig { $0.distanceUnit = unit }
                    }
                )) {
                    ForEach(DistanceUnit.allCases) { unit in
                        Text(unit.displayLabel).tag(unit)
                    }
                }

                Toggle("Pause reminders during full-screen apps", isOn: Binding(
                    get: { coordinator.preferences.eyeBreak.pauseDuringFullScreen },
                    set: { value in
                        coordinator.updateEyeBreakConfig { $0.pauseDuringFullScreen = value }
                    }
                ))
            }

            Section("Today") {
                HStack {
                    Text("Breaks completed today")
                    Spacer()
                    Text("\(coordinator.session.breaksCompletedToday)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Button("Test Break Popup Now") {
                    coordinator.startBreakNow()
                }
            }
        }
        .formStyle(.grouped)
    }

    private var soundAndVoiceView: some View {
        Form {
            Section("Audio Cues") {
                Toggle("Play chime when break completes", isOn: Binding(
                    get: { coordinator.preferences.eyeBreak.soundEnabled },
                    set: { enabled in
                        coordinator.updateEyeBreakConfig { $0.soundEnabled = enabled }
                    }
                ))

                Toggle("Play continuous ambient sound during break", isOn: Binding(
                    get: { coordinator.preferences.eyeBreak.breakAmbientSoundEnabled },
                    set: { enabled in
                        coordinator.updateEyeBreakConfig { $0.breakAmbientSoundEnabled = enabled }
                    }
                ))
                .disabled(!coordinator.preferences.eyeBreak.soundEnabled)

                Toggle("Speak reminder aloud", isOn: Binding(
                    get: { coordinator.preferences.eyeBreak.speakReminderEnabled },
                    set: { enabled in
                        coordinator.updateEyeBreakConfig { $0.speakReminderEnabled = enabled }
                    }
                ))
            }

            Section("Chime & Volume") {
                Picker("Completion chime", selection: Binding(
                    get: { coordinator.preferences.eyeBreak.soundId },
                    set: { id in
                        coordinator.updateEyeBreakConfig { $0.soundId = id }
                    }
                )) {
                    ForEach(coordinator.availableSounds) { sound in
                        Text(sound.displayName).tag(sound.id)
                    }
                }
                .disabled(!coordinator.preferences.eyeBreak.soundEnabled)

                HStack {
                    Text("Volume")
                    Slider(
                        value: Binding(
                            get: { coordinator.preferences.eyeBreak.soundVolume },
                            set: { vol in
                                coordinator.updateEyeBreakConfig { $0.soundVolume = vol }
                            }
                        ),
                        in: EyeBreakConfig.soundVolumeRange
                    )
                    Text("\(Int((coordinator.preferences.eyeBreak.soundVolume * 100).rounded()))%")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }

                HStack {
                    Button("Preview Chime") {
                        coordinator.previewSelectedSound()
                    }
                    Button("Preview Voice") {
                        coordinator.previewVoiceReminder()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
