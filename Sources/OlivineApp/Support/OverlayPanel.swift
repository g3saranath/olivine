import AppKit
import Observation
import SwiftUI

/// A borderless, non-activating panel that floats over every Space and full-screen app
/// without ever taking keyboard focus from the app you're working in.
final class OverlayPanel: NSPanel {
    init(level: NSWindow.Level) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        // Order matters: isFloatingPanel resets the level, so set the level afterwards.
        isFloatingPanel = true
        self.level = level
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        acceptsMouseMovedEvents = true
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// AppKit normally pushes windows below the menu bar; the island belongs in it.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

/// Hosts SwiftUI in a panel that never becomes key. It takes the very first click (instead of spending it
/// on activation) and tracks the pointer itself, because SwiftUI's hover tracking is unreliable while
/// Olivine isn't the active app, which for a menu bar app is nearly always.
final class InteractiveHostingView<Content: View>: NSHostingView<Content> {
    var onPointerInside: ((Bool) -> Void)?
    private var trackingArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        onPointerInside?(true)
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        onPointerInside?(false)
    }
}

/// Hover-to-peek: waits briefly before opening so the pointer can pass through the menu bar,
/// and closes only once the pointer has really left the (possibly resized) window.
@MainActor
@Observable
final class HoverState {
    private(set) var isExpanded: Bool
    @ObservationIgnored weak var window: NSWindow?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private let delay: Duration

    init(expanded: Bool = false, delay: Duration = .milliseconds(160)) {
        isExpanded = expanded
        self.delay = delay
    }

    func pointerInside(_ inside: Bool) {
        if inside { pointerEntered() } else if !pointerIsInside { collapse() }
    }

    func collapse() {
        task?.cancel()
        task = nil
        isExpanded = false
    }

    private func pointerEntered() {
        guard !isExpanded else { return }
        task?.cancel()
        let delay = self.delay
        task = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard let self, !Task.isCancelled, self.pointerIsInside else { return }
            self.isExpanded = true
            // Mouse-exit events can be missed while the window resizes, so also watch the pointer.
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                if !self.pointerIsInside {
                    self.isExpanded = false
                    return
                }
            }
        }
    }

    private var pointerIsInside: Bool {
        guard let frame = window?.frame else { return false }
        return frame.insetBy(dx: -3, dy: -3).contains(NSEvent.mouseLocation)
    }
}

extension View {
    /// Reports the view's ideal size so its panel can be resized to fit.
    func reportingSize(_ onChange: @escaping (CGSize) -> Void) -> some View {
        fixedSize()
            .onGeometryChange(for: CGSize.self, of: { $0.size }, action: onChange)
    }
}

/// Re-runs `apply` whenever any observable value it reads changes.
@MainActor
func observeChanges(_ apply: @escaping @MainActor () -> Void) {
    withObservationTracking(apply) {
        Task { @MainActor in observeChanges(apply) }
    }
}
