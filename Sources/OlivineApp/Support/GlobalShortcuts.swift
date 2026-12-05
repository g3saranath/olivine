import AppKit
import Carbon.HIToolbox

/// System-wide shortcuts that work from any app. Uses the Carbon hot key API, which needs no
/// Accessibility permission.
@MainActor
final class GlobalShortcuts {
    struct Shortcut: Identifiable {
        let id: UInt32
        let keyCode: Int
        let display: String
        let title: String
    }

    static let all: [Shortcut] = [
        Shortcut(id: 1, keyCode: kVK_ANSI_P, display: "⌃⌥P", title: "Start, pause or resume"),
        Shortcut(id: 2, keyCode: kVK_ANSI_O, display: "⌃⌥O", title: "Open or close Olivine"),
        Shortcut(id: 3, keyCode: kVK_ANSI_B, display: "⌃⌥B", title: "Take a break"),
    ]

    static let shared = GlobalShortcuts()

    private var references: [EventHotKeyRef] = []
    private var actions: [UInt32: @MainActor () -> Void] = [:]
    private var eventHandler: EventHandlerRef?

    func enable(_ actions: [UInt32: @MainActor () -> Void]) {
        disable()
        installHandlerIfNeeded()
        self.actions = actions
        for shortcut in Self.all {
            var reference: EventHotKeyRef?
            let id = EventHotKeyID(signature: OSType(0x4F4C_564E), id: shortcut.id)
            let status = RegisterEventHotKey(
                UInt32(shortcut.keyCode), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &reference
            )
            if status == noErr, let reference { references.append(reference) }
        }
    }

    func disable() {
        for reference in references { UnregisterEventHotKey(reference) }
        references.removeAll()
        actions.removeAll()
    }

    private func installHandlerIfNeeded() {
        guard eventHandler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            guard let event else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id
            )
            let shortcut = id.id
            Task { @MainActor in GlobalShortcuts.shared.fire(shortcut) }
            return noErr
        }, 1, &spec, nil, &eventHandler)
    }

    private func fire(_ id: UInt32) {
        actions[id]?()
    }
}
