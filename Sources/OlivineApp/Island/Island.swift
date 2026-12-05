import AppKit
import OlivineCore
import OlivineUI
import SwiftUI

/// Where the island sits: wrapped around the notch on MacBook displays, or as a capsule
/// under the menu bar on displays without one.
struct IslandMetrics: Equatable {
    var hasNotch: Bool
    var notchWidth: CGFloat
    var notchHeight: CGFloat
    /// Width of each wing beside the notch. Kept narrow so menu bar items stay visible.
    var wing: CGFloat = 78

    static func current(for screen: NSScreen) -> IslandMetrics {
        if screen.safeAreaInsets.top > 0,
           let left = screen.auxiliaryTopLeftArea,
           let right = screen.auxiliaryTopRightArea {
            return IslandMetrics(hasNotch: true, notchWidth: right.minX - left.maxX, notchHeight: screen.safeAreaInsets.top)
        }
        return IslandMetrics(hasNotch: false, notchWidth: 0, notchHeight: 30)
    }
}

/// Shows the timer around the notch while a session is active, and a quiet sliver under the notch
/// otherwise, so there is always a way in even when macOS hides the menu bar icon.
///
/// Hover peeks open with quick controls; clicking the island opens (or closes) the full panel.
@MainActor
final class IslandController {
    private let session: SessionController
    private let onToggleDeck: () -> Void
    private let panel = OverlayPanel(level: .statusBar)
    private let hover = HoverState()
    private var screen: NSScreen?

    init(session: SessionController, onToggleDeck: @escaping () -> Void) {
        self.session = session
        self.onToggleDeck = onToggleDeck
        hover.window = panel
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuild() }
        }
        rebuild()
        observeChanges { [weak self] in self?.updateVisibility() }
    }

    private func rebuild() {
        screen = NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main
        guard let screen else { return }
        let view = IslandView(
            session: session,
            metrics: .current(for: screen),
            hover: hover,
            onToggleDeck: { [weak self] in self?.toggleDeck() }
        )
        .reportingSize { [weak self] size in self?.resize(to: size) }
        let host = InteractiveHostingView(rootView: view)
        host.onPointerInside = { [weak self] inside in self?.hover.pointerInside(inside) }
        panel.contentView = host
        resize(to: host.fittingSize)
    }

    private func toggleDeck() {
        hover.collapse()
        onToggleDeck()
    }

    private func resize(to size: CGSize) {
        guard let screen, size.width > 0 else { return }
        let metrics = IslandMetrics.current(for: screen)
        let midX: CGFloat = if let left = screen.auxiliaryTopLeftArea, metrics.hasNotch {
            left.maxX + metrics.notchWidth / 2
        } else {
            screen.frame.midX
        }
        let top = metrics.hasNotch ? screen.frame.maxY : screen.visibleFrame.maxY - 6
        panel.setFrame(NSRect(x: midX - size.width / 2, y: top - size.height, width: size.width, height: size.height), display: true)
    }

    private func updateVisibility() {
        let hasNotch = screen.map { IslandMetrics.current(for: $0).hasNotch } ?? false
        // On displays without a notch an idle capsule would just be clutter, so it waits for a session.
        let visible = session.preferences.showIsland && (session.state.isActive || hasNotch)
        if visible, !panel.isVisible {
            panel.orderFrontRegardless()
        } else if !visible, panel.isVisible {
            panel.orderOut(nil)
        }
    }
}

struct IslandView: View {
    let session: SessionController
    let metrics: IslandMetrics
    let hover: HoverState
    let onToggleDeck: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let snapshot = session.snapshot
        let face = session.preferences.face
        let tokens = OlivineTokens.resolve(.dark)
        let accent = tokens.accent(snapshot.phase, paused: snapshot.isPaused)
        let idle = snapshot.phase == .idle
        // Coming back from being away opens the island with the question, no hover needed.
        let expanded = hover.isExpanded || session.awayNotice != nil
        let sliver = idle && !expanded && metrics.hasNotch
        let collapsedWidth = metrics.hasNotch ? metrics.notchWidth + metrics.wing * 2 : 236

        VStack(spacing: 0) {
            if idle && metrics.hasNotch {
                // Nothing beside the notch while idle; a short brass mark under it says "hover here".
                Color.clear.frame(width: metrics.notchWidth, height: metrics.notchHeight)
                if sliver {
                    Capsule().fill(accent).frame(width: 26, height: 2.5).padding(.bottom, 3)
                }
            } else {
                timeRow(snapshot: snapshot, face: face, tokens: tokens, accent: accent, width: collapsedWidth)
                ProgressHairline(progress: snapshot.phase == .flow ? 1 : snapshot.progress, color: accent, track: tokens.hair2)
                    .frame(width: collapsedWidth - 36, height: 2)
                    .padding(.bottom, 5)
            }

            if expanded {
                IslandDetail(session: session, snapshot: snapshot, face: face, onOpen: onToggleDeck)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 14)
                    .transition(.opacity)
            }
        }
        .frame(width: expanded ? max(collapsedWidth, 460) : (sliver ? metrics.notchWidth : collapsedWidth))
        .background(Color.black, in: islandShape)
        .contentShape(islandShape)
        .environment(\.colorScheme, .dark)
        .onTapGesture(perform: onToggleDeck)
        .animation(reduceMotion ? nil : .snappy(duration: 0.26), value: expanded)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Olivine timer")
        .accessibilityAction(named: "Open Olivine", onToggleDeck)
        .help("Click to open Olivine")
    }

    private func timeRow(snapshot: SessionSnapshot, face: Face, tokens: OlivineTokens, accent: Color, width: CGFloat) -> some View {
        HStack(spacing: 0) {
            HStack(spacing: 6) {
                FaceView(face: face, snapshot: snapshot, style: .bare, motion: false)
                    .frame(width: 20, height: 20)
                if !metrics.hasNotch {
                    Text(snapshot.label).font(.system(size: 12, weight: .semibold)).foregroundStyle(accent)
                }
            }
            .frame(width: metrics.hasNotch ? metrics.wing : nil, alignment: .center)
            if metrics.hasNotch {
                Color.clear.frame(width: metrics.notchWidth)
            } else {
                Spacer(minLength: 12)
            }
            Text(snapshot.timeText)
                .font(.system(size: 13, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(tokens.ink1)
                .frame(width: metrics.hasNotch ? metrics.wing : nil)
        }
        .padding(.horizontal, metrics.hasNotch ? 0 : 12)
        .frame(width: width, height: metrics.notchHeight)
    }

    private var islandShape: some Shape {
        UnevenRoundedRectangle(
            topLeadingRadius: metrics.hasNotch ? 0 : 16,
            bottomLeadingRadius: metrics.hasNotch ? 20 : 16,
            bottomTrailingRadius: metrics.hasNotch ? 20 : 16,
            topTrailingRadius: metrics.hasNotch ? 0 : 16,
            style: .continuous
        )
    }
}

private struct IslandDetail: View {
    let session: SessionController
    let snapshot: SessionSnapshot
    let face: Face
    let onOpen: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            FaceView(face: face, snapshot: snapshot, style: .bare)
                .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow(snapshot.phase, paused: snapshot.isPaused, text: "\(snapshot.label) · \(snapshot.intent.displayName)", size: 10)
                Text(snapshot.timeText)
                    .font(.system(size: 24, weight: .semibold))
                    .monospacedDigit()
                Text(caption)
                    .font(.system(size: 11.5, design: .serif).italic())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if session.awayNotice != nil {
                AwayActions(session: session, compact: true)
            } else {
                SessionActions(session: session, snapshot: snapshot, compact: snapshot.phase != .idle)
            }
            Button(action: onOpen) {
                Label("Open Olivine", systemImage: "ellipsis").labelStyle(.iconOnly)
            }
            .buttonStyle(OlivineButtonStyle(.secondary, phase: snapshot.phase))
            .help("Open Olivine: intent, length, today and faces")
        }
        .padding(.top, 8)
    }

    private var caption: String {
        if let notice = session.awayNotice {
            return "You were away \(LengthWords.minutes(notice.duration)). Paused while you were gone."
        }
        return FaceCaption.text(for: face, snapshot).replacingOccurrences(of: "\n", with: " ")
    }
}

/// A thin progress line under the notch: brass in focus, bright in flow, olive on break.
struct ProgressHairline: View {
    let progress: Double
    let color: Color
    let track: Color

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(color)
                    .frame(width: geometry.size.width * min(1, max(0, progress)))
                    .shadow(color: color.opacity(0.8), radius: 4)
            }
        }
        .accessibilityHidden(true)
    }
}
