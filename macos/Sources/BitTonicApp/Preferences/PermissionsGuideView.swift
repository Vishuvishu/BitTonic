import SwiftUI
import BitTonicCore

struct PermissionsGuideView: View {
    @ObservedObject var coordinator: AppCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Permissions & Privacy")
                    .font(.headline)
                Text("20-20-20 eye breaks require zero permissions. Input Monitoring and Accessibility are only needed if you turn on the optional Trackpad Customizer.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            permissionCard(
                title: "Input Monitoring",
                status: coordinator.inputMonitoringStatus,
                explanation: "Lets BitTonic detect when you hold your modifier chord (Cmd + Option) and use trackpad edge swipes or double-taps. Zero data leaves your Mac.",
                action: { coordinator.openPermissionSettings(.inputMonitoring) }
            )

            permissionCard(
                title: "Accessibility",
                status: coordinator.accessibilityStatus,
                explanation: "Used only for optional quick actions such as Play/Pause Media synthetic key events.",
                action: { coordinator.openPermissionSettings(.accessibility) }
            )

            HStack {
                Label("All processing runs locally · Zero telemetry · Zero accounts", systemImage: "lock.shield.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Refresh Status") {
                    coordinator.refreshPermissionStatuses()
                }
                .controlSize(.small)
            }

            Spacer()
        }
        .padding(20)
        .onAppear {
            coordinator.refreshPermissionStatuses()
        }
    }

    private func permissionCard(
        title: String,
        status: PermissionStatus,
        explanation: String,
        action: @escaping () -> Void
    ) -> some View {
        let isGranted = status == .granted

        return HStack(alignment: .top, spacing: 14) {
            Image(systemName: isGranted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.title3)
                .foregroundStyle(isGranted ? .green : .orange)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(isGranted ? "Granted" : "Not granted")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill((isGranted ? Color.green : Color.orange).opacity(0.16)))
                        .foregroundStyle(isGranted ? .green : .orange)
                }
                Text(explanation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(isGranted ? "Manage…" : "Open Settings") {
                action()
            }
            .controlSize(.small)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.secondary.opacity(0.08))
        )
    }
}
