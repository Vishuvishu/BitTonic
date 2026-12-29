import SwiftUI
import BitTonicCore

struct EyeBreakPreferencesView: View {
    @ObservedObject var coordinator: AppCoordinator

    var body: some View {
        Form {
            Section {
                Toggle("Enable 20-20-20 Eye Breaks", isOn: Binding(
                    get: { coordinator.preferences.eyeBreak.enabled },
                    set: { value in
                        coordinator.updateEyeBreakConfig { $0.enabled = value }
                    }
                ))
                Toggle("Pause reminders during full-screen apps", isOn: Binding(
                    get: { coordinator.preferences.eyeBreak.pauseDuringFullScreen },
                    set: { value in
                        coordinator.updateEyeBreakConfig { $0.pauseDuringFullScreen = value }
                    }
                ))
            }

            Section("Schedule") {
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
            }

            Section("Completion Sound") {
                Toggle("Play chime when break completes", isOn: Binding(
                    get: { coordinator.preferences.eyeBreak.soundEnabled },
                    set: { enabled in
                        coordinator.updateEyeBreakConfig { $0.soundEnabled = enabled }
                    }
                ))

                Picker("Chime", selection: Binding(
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
                    Button("Preview") {
                        coordinator.previewSelectedSound()
                    }
                    .controlSize(.small)
                }
                .disabled(!coordinator.preferences.eyeBreak.soundEnabled)
            }

            Section {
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
        .padding(.vertical, 6)
    }
}
