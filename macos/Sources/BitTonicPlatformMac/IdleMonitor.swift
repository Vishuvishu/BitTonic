import AppKit
import BitTonicCore
import CoreGraphics
import Foundation

public final class IdleMonitor: IdleMonitorProviderProtocol {
    private var workspaceObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []
    private var onSleepOrLock: (() -> Void)?
    private var onWakeOrUnlock: (() -> Void)?

    public init() {}

    deinit {
        stopObservingSystemEvents()
    }

    public func idleSeconds() -> TimeInterval {
        let eventTypes: [CGEventType] = [
            .keyDown,
            .mouseMoved,
            .leftMouseDown,
            .rightMouseDown,
            .scrollWheel,
            .flagsChanged
        ]
        var minSeconds = TimeInterval.greatestFiniteMagnitude
        for type in eventTypes {
            let elapsed = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: type)
            if elapsed >= 0 && elapsed < minSeconds {
                minSeconds = elapsed
            }
        }
        return minSeconds == .greatestFiniteMagnitude ? 0 : minSeconds
    }

    public func isFrontmostFullScreen() -> Bool {
        guard let frontApp = NSWorkspace.shared.frontmostApplication,
              frontApp.bundleIdentifier != Bundle.main.bundleIdentifier else {
            return false
        }

        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let windowInfoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return false
        }

        let screens = NSScreen.screens
        let frontPID = frontApp.processIdentifier

        for info in windowInfoList {
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  pid == frontPID,
                  let layer = info[kCGWindowLayer as String] as? Int,
                  layer == 0,
                  let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
                continue
            }

            for screen in screens {
                let frame = screen.frame
                let matchesWidth = abs(bounds.width - frame.width) <= 2.0
                let matchesHeight = abs(bounds.height - frame.height) <= 2.0
                if matchesWidth && matchesHeight {
                    return true
                }
            }
        }
        return false
    }

    public func startObservingSystemEvents(
        onSleepOrLock: @escaping () -> Void,
        onWakeOrUnlock: @escaping () -> Void
    ) {
        stopObservingSystemEvents()
        self.onSleepOrLock = onSleepOrLock
        self.onWakeOrUnlock = onWakeOrUnlock

        let wsCenter = NSWorkspace.shared.notificationCenter
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                self?.onSleepOrLock?()
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                self?.onWakeOrUnlock?()
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
                self?.onSleepOrLock?()
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
                self?.onWakeOrUnlock?()
            }
        )

        let distCenter = DistributedNotificationCenter.default()
        distributedObservers.append(
            distCenter.addObserver(forName: NSNotification.Name("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
                self?.onSleepOrLock?()
            }
        )
        distributedObservers.append(
            distCenter.addObserver(forName: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
                self?.onWakeOrUnlock?()
            }
        )
    }

    public func stopObservingSystemEvents() {
        let wsCenter = NSWorkspace.shared.notificationCenter
        for observer in workspaceObservers {
            wsCenter.removeObserver(observer)
        }
        workspaceObservers.removeAll()

        let distCenter = DistributedNotificationCenter.default()
        for observer in distributedObservers {
            distCenter.removeObserver(observer)
        }
        distributedObservers.removeAll()

        onSleepOrLock = nil
        onWakeOrUnlock = nil
    }
}
