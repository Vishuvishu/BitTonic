import AppKit
import ApplicationServices
import BitTonicCore
import CoreGraphics
import Foundation

public final class PermissionsManager: PermissionsProviderProtocol {
    public init() {}

    public func inputMonitoringStatus() -> PermissionStatus {
        CGPreflightListenEventAccess() ? .granted : .denied
    }

    public func accessibilityStatus() -> PermissionStatus {
        AXIsProcessTrusted() ? .granted : .denied
    }

    public func openSystemSettings(for permission: RequiredPermission) {
        let urlString: String
        switch permission {
        case .inputMonitoring:
            urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
        case .accessibility:
            urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        }

        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }
}
