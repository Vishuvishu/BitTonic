import SwiftUI
import BitTonicCore

enum TrackpadSection: String, CaseIterable, Identifiable {
    case gestures
    case permissions

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gestures: return "Gestures"
        case .permissions: return "Permissions"
        }
    }
}

struct TrackpadPreferencesView: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var selectedSection: TrackpadSection = .gestures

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
        VStack(spacing: 0) {
            FeatureHeaderView(
                icon: "hand.draw.fill",
                tint: .blue,
                title: "Trackpad Gestures",
                subtitle: "Modifier-gated edge swipes for brightness & volume plus double-tap actions.",
                toggleBinding: Binding(
                    get: { trackpad.enabled },
                    set: { value in
                        coordinator.updateTrackpadConfig { $0.enabled = value }
                    }
                )
            )

            Picker("Section", selection: $selectedSection) {
                ForEach(TrackpadSection.allCases) { section in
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
                case .gestures:
                    gesturesView
                case .permissions:
                    PermissionsGuideView(coordinator: coordinator)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var gesturesView: some View {
        Form {
            if !coordinator.isTrackpadHardwareAvailable || (trackpad.enabled && !coordinator.hasTrackpadPermissions) {
                Section {
                    if !coordinator.isTrackpadHardwareAvailable {
                        Label("No built-in trackpad detected on this Mac.", systemImage: "computermouse")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        HStack {
                            Label("Grant Input Monitoring to activate gestures.", systemImage: "exclamationmark.triangle.fill")
                                .font(.callout)
                                .foregroundStyle(.orange)
                            Spacer()
                            Button("Open Permissions") {
                                selectedSection = .permissions
                            }
                            .controlSize(.small)
                        }
                    }
                }
            }

            Section("Zone Preview") {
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
                .frame(height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1)
                )
            }

            Section("Activation & Sensitivity") {
                Picker("Modifier chord", selection: Binding(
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
                        .foregroundStyle(.secondary)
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
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }

                Toggle("Invert vertical swipe direction", isOn: Binding(
                    get: { trackpad.invertSwipeDirection },
                    set: { value in coordinator.updateTrackpadConfig { $0.invertSwipeDirection = value } }
                ))
            }

            Section("Actions") {
                ForEach(trackpad.rules) { rule in
                    HStack(spacing: 12) {
                        Text(rule.trigger.displayName)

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

                        Toggle("", isOn: Binding(
                            get: { rule.enabled },
                            set: { value in
                                coordinator.updateTrackpadRule(id: rule.id) { $0.enabled = value }
                            }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func zoneBlock(title: String, subtitle: String, color: Color, width: CGFloat) -> some View {
        VStack(spacing: 3) {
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
