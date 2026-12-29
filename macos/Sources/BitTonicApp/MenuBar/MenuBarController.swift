import AppKit
import BitTonicCore

@MainActor
final class MenuBarController: NSObject {
    private var statusItem: NSStatusItem?
    private weak var coordinator: AppCoordinator?

    private let statusHeaderItem = NSMenuItem(title: "BitTonic", action: nil, keyEquivalent: "")
    private let startBreakItem = NSMenuItem(title: "Start Break Now", action: #selector(handleStartBreak), keyEquivalent: "b")
    private let pauseResumeItem = NSMenuItem(title: "Pause Reminders", action: #selector(handleTogglePause), keyEquivalent: "p")
    private let trackpadToggleItem = NSMenuItem(title: "Trackpad Gestures", action: #selector(handleToggleTrackpad), keyEquivalent: "")
    private let preferencesItem = NSMenuItem(title: "Preferences…", action: #selector(handleOpenPreferences), keyEquivalent: ",")
    private let quitItem = NSMenuItem(title: "Quit BitTonic", action: #selector(handleQuit), keyEquivalent: "q")

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        super.init()
    }

    func install() {
        guard statusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "eye", accessibilityDescription: "BitTonic")
            button.imagePosition = .imageLeading
            button.title = " 20:00"
        }

        let menu = NSMenu()
        statusHeaderItem.isEnabled = false
        menu.addItem(statusHeaderItem)
        menu.addItem(.separator())

        for menuItem in [startBreakItem, pauseResumeItem, trackpadToggleItem, preferencesItem, quitItem] {
            menuItem.target = self
        }

        menu.addItem(startBreakItem)
        menu.addItem(pauseResumeItem)
        menu.addItem(.separator())
        menu.addItem(trackpadToggleItem)
        menu.addItem(.separator())
        menu.addItem(preferencesItem)
        menu.addItem(quitItem)

        item.menu = menu
        statusItem = item
        refresh()
    }

    func remove() {
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
        statusItem = nil
    }

    func refresh() {
        guard let coordinator, let button = statusItem?.button else { return }
        let session = coordinator.session
        let mascot = MascotRegistry.profile(for: coordinator.preferences.selectedMascotId)

        switch session.phase {
        case .working:
            let remaining = coordinator.secondsUntilNextBreak
            button.image = NSImage(systemSymbolName: "eye", accessibilityDescription: "BitTonic")
            button.title = " \(formatTime(remaining))"
            statusHeaderItem.title = "\(mascot.displayName) · Next break in \(formatTime(remaining))"
            pauseResumeItem.title = "Pause Reminders"
        case .idle:
            button.image = NSImage(systemSymbolName: "moon.zzz", accessibilityDescription: "BitTonic Idle")
            button.title = ""
            statusHeaderItem.title = "Resting (idle detected)"
            pauseResumeItem.title = "Pause Reminders"
        case .paused:
            button.image = NSImage(systemSymbolName: "pause.circle", accessibilityDescription: "BitTonic Paused")
            button.title = ""
            statusHeaderItem.title = "Reminders paused"
            pauseResumeItem.title = "Resume Reminders"
        case .prompting:
            button.image = NSImage(systemSymbolName: "eye.circle.fill", accessibilityDescription: "Break Ready")
            button.title = " Break!"
            statusHeaderItem.title = "\(mascot.displayName) is ready for a break"
            pauseResumeItem.title = "Pause Reminders"
        case .snoozed:
            button.image = NSImage(systemSymbolName: "clock", accessibilityDescription: "Snoozed")
            button.title = " Snoozed"
            statusHeaderItem.title = "Break snoozed"
            pauseResumeItem.title = "Pause Reminders"
        case .breaking:
            button.image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "Breaking")
            button.title = " \(session.remainingBreakSeconds)s"
            statusHeaderItem.title = "Eye break in progress (\(session.remainingBreakSeconds)s)"
            pauseResumeItem.title = "Pause Reminders"
        case .celebrating:
            button.image = NSImage(systemSymbolName: "star.fill", accessibilityDescription: "Done")
            button.title = " Nice!"
            statusHeaderItem.title = "Break complete!"
            pauseResumeItem.title = "Pause Reminders"
        }

        trackpadToggleItem.state = coordinator.preferences.trackpad.enabled ? .on : .off
        startBreakItem.isEnabled = coordinator.preferences.eyeBreak.enabled
    }

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }

    @objc private func handleStartBreak() {
        coordinator?.startBreakNow()
    }

    @objc private func handleTogglePause() {
        coordinator?.toggleEyeBreakPause()
    }

    @objc private func handleToggleTrackpad() {
        coordinator?.updateTrackpadConfig { $0.enabled.toggle() }
    }

    @objc private func handleOpenPreferences() {
        coordinator?.showPreferencesWindow()
    }

    @objc private func handleQuit() {
        NSApp.terminate(nil)
    }
}
