import AppKit
import BitTonicCore
import SwiftUI

@MainActor
final class HUDPanelController {
    private var panel: NSPanel?
    private weak var coordinator: AppCoordinator?
    private var screenObserver: NSObjectProtocol?

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.repositionIfVisible()
            }
        }
    }

    deinit {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
    }

    func update(for state: HUDState) {
        if state == .hidden {
            hide()
            return
        }

        let targetSize = preferredSize(for: state)
        ensurePanel()
        guard let panel else { return }

        guard let screen = activeScreen() else { return }
        let targetFrame = computeFrame(size: targetSize, on: screen)
        if panel.isVisible {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.22
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().setFrame(targetFrame, display: true)
            }
        } else {
            let startFrame = targetFrame.offsetBy(dx: 0, dy: 14)
            panel.setFrame(startFrame, display: false)
            panel.alphaValue = 0.0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.24
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().setFrame(targetFrame, display: true)
                panel.animator().alphaValue = 1.0
            }
        }
    }

    func hide() {
        guard let panel, panel.isVisible else { return }
        let exitFrame = panel.frame.offsetBy(dx: 0, dy: 10)
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.18
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().setFrame(exitFrame, display: true)
            panel.animator().alphaValue = 0.0
        }, completionHandler: { [weak self] in
            Task { @MainActor in
                guard self?.coordinator?.hudState == .hidden else { return }
                self?.panel?.orderOut(nil)
            }
        })
    }

    private func ensurePanel() {
        guard panel == nil, let coordinator else { return }

        let contentView = NSHostingView(rootView: HUDContainerView(coordinator: coordinator))
        let newPanel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 84),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        newPanel.isFloatingPanel = true
        newPanel.level = .statusBar
        newPanel.backgroundColor = .clear
        newPanel.isOpaque = false
        newPanel.hasShadow = true
        newPanel.hidesOnDeactivate = false
        newPanel.ignoresMouseEvents = false
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        newPanel.contentView = contentView
        panel = newPanel
    }

    private func preferredSize(for state: HUDState) -> NSSize {
        switch state {
        case .hidden:
            return NSSize(width: 0, height: 0)
        case .meter:
            return NSSize(width: 248, height: 54)
        case .actionToast:
            return NSSize(width: 224, height: 48)
        case .eyeBreakPrompt:
            return NSSize(width: 390, height: 92)
        case .eyeBreakCountdown:
            return NSSize(width: 340, height: 74)
        case .eyeBreakCelebrate:
            return NSSize(width: 330, height: 78)
        }
    }

    private func activeScreen() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        if let hovered = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) {
            return hovered
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    private func computeFrame(size: NSSize, on screen: NSScreen) -> NSRect {
        let frame = screen.frame
        let topSafeInset: CGFloat
        if #available(macOS 12.0, *), screen.safeAreaInsets.top > 0 {
            topSafeInset = screen.safeAreaInsets.top
        } else {
            topSafeInset = max(0, frame.maxY - screen.visibleFrame.maxY)
        }

        let topMargin: CGFloat = topSafeInset + 8.0
        let x = frame.midX - (size.width / 2.0)
        let y = frame.maxY - topMargin - size.height

        return NSRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
    }

    private func repositionIfVisible() {
        guard let panel, panel.isVisible, let coordinator, let screen = activeScreen() else { return }
        let size = preferredSize(for: coordinator.hudState)
        let frame = computeFrame(size: size, on: screen)
        panel.setFrame(frame, display: true)
    }
}
