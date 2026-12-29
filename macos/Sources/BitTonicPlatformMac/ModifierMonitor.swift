import AppKit
import BitTonicCore
import Foundation

public final class ModifierMonitor {
    public private(set) var activeModifiers: Set<ModifierKey> = []
    public private(set) var isTypingCollisionActive = false

    private var globalFlagsMonitor: Any?
    private var localFlagsMonitor: Any?
    private var globalKeyMonitor: Any?
    private var localKeyMonitor: Any?

    private var onModifierChange: ((Set<ModifierKey>) -> Void)?
    private var onTypingCollision: (() -> Void)?

    public init() {}

    deinit {
        stop()
    }

    public func start(
        onModifierChange: @escaping (Set<ModifierKey>) -> Void,
        onTypingCollision: @escaping () -> Void
    ) {
        stop()
        self.onModifierChange = onModifierChange
        self.onTypingCollision = onTypingCollision

        globalFlagsMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event.modifierFlags)
        }
        localFlagsMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event.modifierFlags)
            return event
        }
        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] _ in
            self?.handleKeyDown()
        }
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyDown()
            return event
        }
    }

    public func stop() {
        if let monitor = globalFlagsMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = localFlagsMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = globalKeyMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = localKeyMonitor { NSEvent.removeMonitor(monitor) }

        globalFlagsMonitor = nil
        localFlagsMonitor = nil
        globalKeyMonitor = nil
        localKeyMonitor = nil

        activeModifiers = []
        isTypingCollisionActive = false
        onModifierChange = nil
        onTypingCollision = nil
    }

    private func handleFlagsChanged(_ flags: NSEvent.ModifierFlags) {
        var next: Set<ModifierKey> = []
        if flags.contains(.command) { next.insert(.command) }
        if flags.contains(.option) { next.insert(.option) }
        if flags.contains(.control) { next.insert(.control) }
        if flags.contains(.shift) { next.insert(.shift) }

        if next.isEmpty {
            isTypingCollisionActive = false
        }

        guard next != activeModifiers else { return }
        activeModifiers = next
        onModifierChange?(isTypingCollisionActive ? [] : next)
    }

    private func handleKeyDown() {
        guard !activeModifiers.isEmpty else { return }
        isTypingCollisionActive = true
        onTypingCollision?()
        onModifierChange?([])
    }
}
