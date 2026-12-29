import SwiftUI
import BitTonicCore

struct HUDContainerView: View {
    @ObservedObject var coordinator: AppCoordinator

    var body: some View {
        ZStack {
            switch coordinator.hudState {
            case .hidden:
                EmptyView()

            case let .meter(kind, value, supported):
                HUDMeterView(kind: kind, value: value, supported: supported)
                    .background(hudBackground(cornerRadius: 18))

            case let .actionToast(label, symbolName):
                HStack(spacing: 10) {
                    Image(systemName: symbolName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                    Text(label)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(hudBackground(cornerRadius: 20))

            case let .eyeBreakPrompt(mascot, message):
                let accent = Color(hex: MascotRegistry.profile(for: mascot).accentColorHex)
                HStack(spacing: 12) {
                    MascotView(mascot: mascot, state: .prompt, size: 44)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(message)
                            .font(.callout.weight(.medium))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8) {
                            Button {
                                coordinator.playEyeBreak()
                            } label: {
                                Label("Play", systemImage: "play.fill")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(accent)
                            .controlSize(.small)

                            Button("Snooze") {
                                coordinator.snoozeEyeBreak()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)

                            Button("Skip") {
                                coordinator.skipEyeBreak()
                            }
                            .buttonStyle(.plain)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(hudBackground(cornerRadius: 20, border: accent.opacity(0.45)))

            case let .eyeBreakCountdown(mascot, remaining, total):
                let accent = Color(hex: MascotRegistry.profile(for: mascot).accentColorHex)
                let progress = total > 0 ? Double(total - remaining) / Double(total) : 0.0

                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(accent.opacity(0.22), lineWidth: 3)

                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .trim(from: 0, to: CGFloat(min(max(progress, 0.02), 1.0)))
                        .stroke(
                            accent,
                            style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                        )
                        .animation(.linear(duration: 0.95), value: remaining)

                    HStack(spacing: 12) {
                        MascotView(mascot: mascot, state: .active, size: 42)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Rest your eyes afar")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text("Breathe & soften your gaze (\(coordinator.preferences.eyeBreak.distanceUnit.formattedDistance))")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text("\(remaining)s")
                            .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(accent)

                        Button {
                            coordinator.skipEyeBreak()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .padding(6)
                                .background(Circle().fill(Color.primary.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                        .help("End break early")
                    }
                    .padding(.horizontal, 16)
                }
                .background(hudBackground(cornerRadius: 22))

            case let .eyeBreakCelebrate(mascot, message):
                let accent = Color(hex: MascotRegistry.profile(for: mascot).accentColorHex)
                HStack(spacing: 12) {
                    MascotView(mascot: mascot, state: .celebrate, size: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(MascotRegistry.profile(for: mascot).displayName + " says:")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(accent)
                        Text(message)
                            .font(.callout.weight(.semibold))
                            .lineLimit(2)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(hudBackground(cornerRadius: 22, border: accent.opacity(0.65)))
            }
        }
        .padding(4)
    }

    private func hudBackground(cornerRadius: CGFloat, border: Color = Color.primary.opacity(0.14)) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.regularMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(border, lineWidth: 1)
            )
    }
}
