import AppKit
import OlivineCore
import OlivineUI
import SwiftUI

/// The optional floating pill: stays above full-screen apps and can be dragged anywhere.
@MainActor
final class PillController {
    private let session: SessionController
    private let panel = OverlayPanel(level: .floating)
    private let hover = HoverState(delay: .milliseconds(60))
    private var size: CGSize = .zero
    private var dragStart: (mouse: CGPoint, topLeft: CGPoint)?
    private static let positionKey = "pill.topLeft"

    /// Top-left corner in screen coordinates, remembered between launches.
    private var topLeft: CGPoint {
        didSet { UserDefaults.standard.set([topLeft.x, topLeft.y], forKey: Self.positionKey) }
    }

    init(session: SessionController) {
        self.session = session
        if let saved = UserDefaults.standard.array(forKey: Self.positionKey) as? [CGFloat], saved.count == 2 {
            topLeft = CGPoint(x: saved[0], y: saved[1])
        } else {
            let visible = NSScreen.main?.visibleFrame ?? .zero
            topLeft = CGPoint(x: visible.maxX - 320, y: visible.maxY - 16)
        }
        panel.hasShadow = true
        hover.window = panel
        let view = PillView(
            session: session,
            hover: hover,
            onDrag: { [weak self] in self?.dragChanged() },
            onDragEnd: { [weak self] in self?.dragStart = nil }
        )
        .reportingSize { [weak self] size in self?.resize(to: size) }
        let host = InteractiveHostingView(rootView: view)
        host.onPointerInside = { [weak self] inside in self?.hover.pointerInside(inside) }
        panel.contentView = host
        resize(to: host.fittingSize)
        observeChanges { [weak self] in self?.updateVisibility() }
    }

    private func resize(to newSize: CGSize) {
        guard newSize.width > 0 else { return }
        size = newSize
        place()
    }

    private func place() {
        var frame = NSRect(x: topLeft.x, y: topLeft.y - size.height, width: size.width, height: size.height)
        if let visible = (panel.screen ?? NSScreen.main)?.visibleFrame {
            frame.origin.x = min(max(frame.minX, visible.minX + 4), visible.maxX - frame.width - 4)
            frame.origin.y = min(max(frame.minY, visible.minY + 4), visible.maxY - frame.height - 4)
        }
        panel.setFrame(frame, display: true)
        panel.invalidateShadow()
    }

    private func dragChanged() {
        let mouse = NSEvent.mouseLocation
        if dragStart == nil { dragStart = (mouse, CGPoint(x: panel.frame.minX, y: panel.frame.maxY)) }
        guard let start = dragStart else { return }
        topLeft = CGPoint(x: start.topLeft.x + mouse.x - start.mouse.x, y: start.topLeft.y + mouse.y - start.mouse.y)
        place()
    }

    private func updateVisibility() {
        let visible = session.preferences.showPill
        if visible, !panel.isVisible {
            panel.orderFrontRegardless()
        } else if !visible, panel.isVisible {
            panel.orderOut(nil)
        }
    }
}

struct PillView: View {
    let session: SessionController
    let hover: HoverState
    let onDrag: () -> Void
    let onDragEnd: () -> Void
    @Environment(\.olivine) private var tokens
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let snapshot = session.snapshot
        let hovering = hover.isExpanded
        HStack(spacing: 10) {
            FaceView(face: session.preferences.face, snapshot: snapshot, style: .bare, motion: false)
                .frame(width: 28, height: 28)
            Text(snapshot.timeText)
                .font(.system(size: 18, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(tokens.ink1)
            Text(subtitle(snapshot))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(snapshot.phase == .flow ? tokens.olive : tokens.ink2)
            if hovering {
                Rectangle().fill(tokens.hair2).frame(width: 1, height: 22)
                SessionActions(session: session, snapshot: snapshot, compact: true)
                    .transition(.opacity)
            }
        }
        .padding(.leading, 9)
        .padding(.trailing, hovering ? 8 : 16)
        .frame(height: 46)
        .background {
            ZStack {
                BehindWindowBlur()
                Capsule().fill(tokens.canvas.opacity(0.62))
            }
            .clipShape(Capsule())
        }
        .overlay(Capsule().strokeBorder(tokens.hair2, lineWidth: 0.5))
        .contentShape(Capsule())
        .gesture(DragGesture(minimumDistance: 3).onChanged { _ in onDrag() }.onEnded { _ in onDragEnd() })
        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: hovering)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Olivine timer, \(snapshot.label), \(snapshot.timeText)")
    }

    private func subtitle(_ snapshot: SessionSnapshot) -> String {
        switch snapshot.phase {
        case .idle: LengthWords.short(snapshot.plannedFocus)
        case .focus: snapshot.isPaused ? "Paused" : (snapshot.intention.isEmpty ? snapshot.intent.displayName : snapshot.intention)
        case .flow: "\(LengthWords.short(snapshot.bankedRest)) rest"
        case .rest: snapshot.restFinished ? "Ready" : "Break"
        }
    }
}

/// Blurs whatever is behind the panel, so the pill reads over any wallpaper or app.
struct BehindWindowBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
    }
}
