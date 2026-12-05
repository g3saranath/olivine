import AppKit
import OlivineUI
import SwiftUI

/// The control deck in a panel under the notch. Shown when Olivine is opened from Finder, Spotlight
/// or the Dock, because on a crowded notched menu bar macOS can hide the status item entirely.
@MainActor
final class DeckPanelController: NSObject, NSWindowDelegate {
    private let session: SessionController
    private var panel: DeckPanel?

    init(session: SessionController) {
        self.session = session
    }

    func show() {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
    }

    func hide() {
        panel?.orderOut(nil)
    }

    /// A click on the island opens the panel, and a second click closes it.
    func toggle() {
        if panel?.isVisible == true { hide() } else { show() }
    }

    private func makePanel() -> DeckPanel {
        let panel = DeckPanel()
        panel.delegate = self
        let content = ControlDeck()
            .environment(session)
            .background {
                ZStack {
                    BehindWindowBlur(material: .popover)
                    Color(nsColor: .windowBackgroundColor).opacity(0.55)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.08), lineWidth: 0.5))
            .reportingSize { [weak self, weak panel] size in
                guard let panel else { return }
                self?.place(panel, size: size)
            }
        panel.contentView = NSHostingView(rootView: content)
        place(panel, size: panel.contentView?.fittingSize ?? CGSize(width: 340, height: 600))
        return panel
    }

    /// Centred under the notch (or the menu bar on other displays).
    private func place(_ panel: NSPanel, size: CGSize) {
        guard size.width > 0 else { return }
        let screen = NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let origin = CGPoint(x: visible.midX - size.width / 2, y: visible.maxY - size.height - 8)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.invalidateShadow()
    }

    /// Behaves like a menu: clicking another app or window dismisses it. Its own menus don't.
    func windowDidResignKey(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let panel = self.panel else { return }
                if let key = NSApp.keyWindow, key === panel || key.parent === panel { return }
                panel.orderOut(nil)
            }
        }
    }
}

final class DeckPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    // Key so the intention field can take typing and Space can pause.
    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        orderOut(nil)
    }
}

/// Opens the Settings scene from anywhere. The menu bar label registers SwiftUI's action, which
/// keeps working even when the status item itself is hidden behind the notch.
@MainActor
enum SettingsOpener {
    static var action: OpenSettingsAction?

    static func open() {
        NSApp.activate()
        action?()
    }
}
