import SwiftUI
import BitTonicCore

enum SettingsFeature: String, CaseIterable, Identifiable {
    case eyeRest
    case trackpadGestures
    case general

    var id: String { rawValue }

    var title: String {
        switch self {
        case .eyeRest: return "Eye Rest"
        case .trackpadGestures: return "Trackpad Gestures"
        case .general: return "General"
        }
    }

    var icon: String {
        switch self {
        case .eyeRest: return "eye.fill"
        case .trackpadGestures: return "hand.draw.fill"
        case .general: return "gearshape.fill"
        }
    }

    var tint: Color {
        switch self {
        case .eyeRest: return .green
        case .trackpadGestures: return .blue
        case .general: return .gray
        }
    }
}

struct PreferencesWindowView: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var selectedFeature: SettingsFeature? = .eyeRest

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedFeature) {
                Section("Features") {
                    featureRow(.eyeRest, isEnabled: coordinator.preferences.eyeBreak.enabled)
                    featureRow(.trackpadGestures, isEnabled: coordinator.preferences.trackpad.enabled)
                }

                Section("App") {
                    featureRow(.general, isEnabled: nil)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 195, ideal: 215, max: 250)
        } detail: {
            Group {
                switch selectedFeature ?? .eyeRest {
                case .eyeRest:
                    EyeBreakPreferencesView(coordinator: coordinator)
                case .trackpadGestures:
                    TrackpadPreferencesView(coordinator: coordinator)
                case .general:
                    GeneralPreferencesView(coordinator: coordinator)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(minWidth: 740, minHeight: 540)
    }

    private func featureRow(_ feature: SettingsFeature, isEnabled: Bool?) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(feature.tint.opacity(0.18))
                    .frame(width: 24, height: 24)
                Image(systemName: feature.icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(feature.tint)
            }

            Text(feature.title)
                .font(.body)

            Spacer(minLength: 4)

            if let isEnabled {
                Circle()
                    .fill(isEnabled ? Color.green : Color.secondary.opacity(0.35))
                    .frame(width: 7, height: 7)
                    .accessibilityLabel(isEnabled ? "Enabled" : "Disabled")
            }
        }
        .padding(.vertical, 2)
        .tag(feature)
    }
}

struct FeatureHeaderView: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    var toggleBinding: Binding<Bool>?

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(tint.opacity(0.18))
                    .frame(width: 42, height: 42)
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(tint)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let toggleBinding {
                Toggle("", isOn: toggleBinding)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 12)
    }
}
