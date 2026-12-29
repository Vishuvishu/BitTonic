import AppKit
import SwiftUI
import BitTonicCore

struct GeneralPreferencesView: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var showResetConfirmation = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
    }

    var body: some View {
        VStack(spacing: 0) {
            FeatureHeaderView(
                icon: "gearshape.fill",
                tint: .gray,
                title: "General",
                subtitle: "Startup behavior, local privacy & app info."
            )

            Divider()

            Form {
                Section("Startup") {
                    Toggle("Launch BitTonic at login", isOn: Binding(
                        get: { coordinator.preferences.launchAtLogin },
                        set: { value in coordinator.setLaunchAtLogin(value) }
                    ))
                }

                Section("Local-First Privacy") {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Zero accounts, zero analytics, zero network requests.", systemImage: "lock.shield.fill")
                            .font(.callout.weight(.medium))
                        Text("Preferences file: \(coordinator.preferencesFilePath)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }

                Section("About & Maintenance") {
                    HStack(spacing: 12) {
                        if let appIcon = NSApp.applicationIconImage {
                            Image(nsImage: appIcon)
                                .resizable()
                                .frame(width: 44, height: 44)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("BitTonic")
                                .font(.headline)
                            Text("Version \(appVersion) · MIT License")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)

                    HStack {
                        Button("Show Onboarding Again") {
                            coordinator.showOnboardingWindow()
                        }
                        Spacer()
                        Button("Reset to Defaults…", role: .destructive) {
                            showResetConfirmation = true
                        }
                    }
                }
            }
            .formStyle(.grouped)
        }
        .confirmationDialog(
            "Reset all BitTonic preferences to defaults?",
            isPresented: $showResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Reset to Defaults", role: .destructive) {
                coordinator.resetPreferences()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
