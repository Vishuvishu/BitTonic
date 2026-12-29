import SwiftUI
import BitTonicCore

struct MascotPreferencesView: View {
    @ObservedObject var coordinator: AppCoordinator

    private var selectedMascot: MascotID {
        coordinator.preferences.selectedMascotId
    }

    private var selectedTone: ToneID {
        coordinator.preferences.selectedToneId
    }

    private var sampleMessage: String {
        ToneRegistry.tone(for: selectedTone).renderPrompt(
            index: 0,
            distanceUnit: coordinator.preferences.eyeBreak.distanceUnit,
            durationSeconds: coordinator.preferences.eyeBreak.breakDurationSeconds
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Desk Buddy")
                    .font(.headline)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                    ForEach(MascotRegistry.all) { profile in
                        let isSelected = selectedMascot == profile.id
                        let accent = Color(hex: profile.accentColorHex)

                        Button {
                            coordinator.selectMascot(profile.id, syncDefaultSound: true)
                        } label: {
                            VStack(spacing: 6) {
                                MascotView(
                                    mascot: profile.id,
                                    state: isSelected ? .active : .idle,
                                    size: 46
                                )
                                Text(profile.displayName)
                                    .font(.caption.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity, minHeight: 88)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isSelected ? accent.opacity(0.16) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(isSelected ? accent : Color.clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(MascotRegistry.profile(for: selectedMascot).tagline)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Divider()

                Text("Reminder Tone")
                    .font(.headline)

                Picker("Tone", selection: Binding(
                    get: { selectedTone },
                    set: { coordinator.selectTone($0) }
                )) {
                    ForEach(ToneRegistry.all) { tone in
                        Text(tone.displayName).tag(tone.id)
                    }
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Sample Prompt")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        MascotView(mascot: selectedMascot, state: .prompt, size: 36)
                        Text(sampleMessage)
                            .font(.callout)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.secondary.opacity(0.08))
                    )
                }
            }
            .padding(20)
        }
    }
}
