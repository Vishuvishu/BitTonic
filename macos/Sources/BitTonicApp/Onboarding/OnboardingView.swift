import SwiftUI
import BitTonicCore

struct OnboardingView: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var selectedMascot: MascotID
    @State private var selectedTone: ToneID

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        _selectedMascot = State(initialValue: coordinator.preferences.selectedMascotId)
        _selectedTone = State(initialValue: coordinator.preferences.selectedToneId)
    }

    private var previewMessage: String {
        ToneRegistry.tone(for: selectedTone).renderPrompt(
            index: 0,
            distanceUnit: coordinator.preferences.eyeBreak.distanceUnit,
            durationSeconds: coordinator.preferences.eyeBreak.breakDurationSeconds
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            VStack(alignment: .leading, spacing: 6) {
                Text("Welcome to BitTonic")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text("Pick your desk buddy and how they remind you to rest your eyes every 20 minutes.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Mascot Grid
            VStack(alignment: .leading, spacing: 10) {
                Text("Choose your Desk Buddy")
                    .font(.headline)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                    ForEach(MascotRegistry.all) { profile in
                        let isSelected = selectedMascot == profile.id
                        let accent = Color(hex: profile.accentColorHex)

                        Button {
                            selectedMascot = profile.id
                        } label: {
                            VStack(spacing: 8) {
                                MascotView(
                                    mascot: profile.id,
                                    state: isSelected ? .celebrate : .idle,
                                    size: 52
                                )
                                Text(profile.displayName)
                                    .font(.subheadline.weight(.semibold))
                                Text(profile.vibe)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 118)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isSelected ? accent.opacity(0.14) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(isSelected ? accent : Color.clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Tone Picker
            VStack(alignment: .leading, spacing: 10) {
                Text("Choose a reminder tone")
                    .font(.headline)

                HStack(spacing: 10) {
                    ForEach(ToneRegistry.all) { tone in
                        let isSelected = selectedTone == tone.id
                        Button {
                            selectedTone = tone.id
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(tone.displayName)
                                    .font(.subheadline.weight(.semibold))
                                Text(tone.description)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Live Top-Bar Preview
            HStack(spacing: 12) {
                MascotView(mascot: selectedMascot, state: .prompt, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(MascotRegistry.profile(for: selectedMascot).displayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(previewMessage)
                        .font(.callout.weight(.medium))
                }
                Spacer()
                Text("Preview")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.secondary.opacity(0.16)))
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.18), lineWidth: 1)
            )

            Spacer(minLength: 4)

            // Footer
            HStack {
                Label("100% local · Zero permissions needed for eye breaks", systemImage: "lock.shield")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Start BitTonic") {
                    coordinator.completeOnboarding(mascot: selectedMascot, tone: selectedTone)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 680, height: 500)
    }
}
