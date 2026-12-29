import SwiftUI
import BitTonicCore

struct TrackpadPreferencesView: View {
    @ObservedObject var coordinator: AppCoordinator

    private static let chordPresets: [(label: String, keys: [ModifierKey])] = [
        ("⌘ + ⌥ (Cmd + Option)", [.command, .option]),
        ("⌃ + ⌥ (Control + Option)", [.control, .option]),
        ("⌘ + ⌃ (Cmd + Control)", [.command, .control]),
        ("⌘ + ⇧ (Cmd + Shift)", [.command, .shift])
    ]

    private var trackpad: TrackpadConfig {
        coordinator.preferences.trackpad
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Toggle("Enable Trackpad Customizer", isOn: Binding(
                        get: { trackpad.enabled },
                        set: { value in
                            coordinator.updateTrackpadConfig { $0.enabled = value }
                        }
                    ))
                    .font(.headline)

                    Spacer()

                    if !coordinator.isTrackpadHardwareAvailable {
                        Label("No trackpad detected", systemImage: "computermouse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if trackpad.enabled && !coordinator.hasTrackpadPermissions {
                        Label("Permissions needed", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                // Mini Trackpad Preview
                VStack(alignment: .leading, spacing: 6) {
                    Text("Zone Preview")
                        .font(.subheadline.weight(.semibold))

                    GeometryReader { geo in
                        let edgeW = geo.size.width * CGFloat(trackpad.edgeZoneWidth)
                        let centerW = max(0, geo.size.width - edgeW * 2)

                        HStack(spacing: 0) {
                            zoneBlock(
                                title: "Left Edge",
                                subtitle: "Brightness",
                                color: .yellow.opacity(0.28),
                                width: edgeW
                            )
                            Rectangle().fill(Color.primary.opacity(0.14)).frame(width: 1)
                            zoneBlock(
                                title: "Center",
                                subtitle: actionLabel(for: .centerDoubleTap),
                                color: .secondary.opacity(0.08),
                                width: centerW
                            )
                            Rectangle().fill(Color.primary.opacity(0.14)).frame(width: 1)
                            zoneBlock(
                                title: "Right Edge",
                                subtitle: "Volume",
                                color: .accentColor.opacity(0.22),
                                width: edgeW
                            )
                        }
                    }
                    .frame(height: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.22), lineWidth: 1.5)
                    )
                }

                // Controls
                Form {
                    Picker("Activation modifier chord", selection: Binding(
                        get: { Set(trackpad.modifierChord) },
                        set: { selected in
                            let ordered = ModifierKey.allCases.filter { selected.contains($0) }
                            coordinator.updateTrackpadConfig { $0.modifierChord = ordered }
                        }
                    )) {
                        ForEach(Self.chordPresets, id: \.label) { preset in
                            Text(preset.label).tag(Set(preset.keys))
                        }
                    }

                    HStack {
                        Text("Edge zone width")
                        Slider(
                            value: Binding(
                                get: { trackpad.edgeZoneWidth },
                                set: { value in coordinator.updateTrackpadConfig { $0.edgeZoneWidth = value } }
                            ),
                            in: TrackpadConfig.edgeZoneWidthRange
                        )
                        Text("\(Int((trackpad.edgeZoneWidth * 100).rounded()))%")
                            .monospacedDigit()
                            .frame(width: 38, alignment: .trailing)
                    }

                    HStack {
                        Text("Swipe sensitivity")
                        Slider(
                            value: Binding(
                                get: { trackpad.swipeSensitivity },
                                set: { value in coordinator.updateTrackpadConfig { $0.swipeSensitivity = value } }
                            ),
                            in: TrackpadConfig.swipeSensitivityRange
                        )
                        Text(String(format: "%.1fx", trackpad.swipeSensitivity))
                            .monospacedDigit()
                            .frame(width: 38, alignment: .trailing)
                    }

                    Toggle("Invert vertical swipe direction", isOn: Binding(
                        get: { trackpad.invertSwipeDirection },
                        set: { value in coordinator.updateTrackpadConfig { $0.invertSwipeDirection = value } }
                    ))
                }
                .formStyle(.grouped)
                .frame(height: 196)

                // Gesture Rules & Double-Tap Slots
                VStack(alignment: .leading, spacing: 10) {
                    Text("Gestures & Double-Tap Actions")
                        .font(.subheadline.weight(.semibold))

                    ForEach(trackpad.rules) { rule in
                        HStack(spacing: 12) {
                            Toggle(isOn: Binding(
                                get: { rule.enabled },
                                set: { value in
                                    coordinator.updateTrackpadRule(id: rule.id) { $0.enabled = value }
                                }
                            )) {
                                Text(rule.trigger.displayName)
                                    .font(.callout.weight(.medium))
                            }
                            .toggleStyle(.switch)

                            Spacer()

                            if rule.trigger == .leftEdgeSwipe || rule.trigger == .rightEdgeSwipe {
                                Label(rule.action.displayName, systemImage: rule.action.symbolName)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            } else {
                                Picker("", selection: Binding(
                                    get: { rule.action },
                                    set: { action in
                                        coordinator.updateTrackpadRule(id: rule.id) {
                                            $0.action = action
                                            $0.enabled = (action != .none)
                                        }
                                    }
                                )) {
                                    ForEach(TrackpadAction.doubleTapOptions) { option in
                                        Text(option.displayName).tag(option)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 190)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.secondary.opacity(0.08))
                        )
                    }
                }
            }
            .padding(20)
        }
    }

    private func zoneBlock(title: String, subtitle: String, color: Color, width: CGFloat) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2.weight(.semibold))
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: max(0, width))
        .frame(maxHeight: .infinity)
        .background(color)
    }

    private func actionLabel(for trigger: GestureTrigger) -> String {
        guard let rule = trackpad.rule(for: trigger), rule.enabled else {
            return "Off"
        }
        return rule.action.displayName
    }
}
