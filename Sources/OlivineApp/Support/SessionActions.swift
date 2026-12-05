import OlivineCore
import OlivineUI
import SwiftUI

/// The actions for the current moment. Exactly one is the brass (or olive) primary.
struct SessionActions: View {
    let session: SessionController
    let snapshot: SessionSnapshot
    /// Icon-only buttons for the island and pill.
    var compact = false
    var large = false
    /// Space toggles the primary action. Off where a text field may be focused.
    var spaceShortcut = false

    var body: some View {
        HStack(spacing: 6) {
            switch snapshot.phase {
            case .idle:
                primary("Start focus · \(LengthWords.short(snapshot.plannedFocus))", "play.fill") { session.startFocus() }
            case .focus:
                primary(snapshot.isPaused ? "Resume" : "Pause", snapshot.isPaused ? "play.fill" : "pause.fill") {
                    session.togglePause()
                }
                secondary("+5m", help: "Add five minutes") { session.extend() }
                if compact {
                    secondary("Break now", symbol: "cup.and.saucer.fill") { session.takeBreak() }
                } else {
                    breakMenu(symbol: "cup.and.saucer.fill")
                }
            case .flow:
                primary("Break · \(LengthWords.short(earnedBreak))", "cup.and.saucer.fill") { session.takeBreak() }
                if !compact {
                    breakMenu(symbol: "chevron.down")
                }
                secondary("End session", symbol: "stop.fill") { session.endSession() }
            case .rest where snapshot.restFinished:
                primary("Start focus", "play.fill") { session.startFocus() }
                secondary("Done for now", symbol: "stop.fill") { session.endSession() }
            case .rest:
                primary("Resume focus", "play.fill") { session.startFocus() }
                secondary("+1m", help: "Add a minute to the break") { session.extend() }
                secondary("End break", symbol: "forward.end.fill") { session.endSession() }
            }
        }
        // In tight spaces the caption truncates, never the buttons.
        .fixedSize(horizontal: compact, vertical: false)
    }

    /// The break this block would start right now.
    private var earnedBreak: TimeInterval {
        session.preferences.restLength(forFocus: snapshot.stageTarget - snapshot.remaining, longBreak: false)
    }

    private func breakMenu(symbol: String) -> some View {
        Menu {
            Button("Take \(session.preferences.breakMode == .fixed ? "a" : "the earned") \(LengthWords.short(earnedBreak)) break") {
                session.takeBreak()
            }
            Divider()
            ForEach([3, 5, 10, 15], id: \.self) { minutes in
                Button("\(minutes)-minute break") { session.takeBreak(length: TimeInterval(minutes * 60)) }
            }
        } label: {
            Label("Break options", systemImage: symbol).labelStyle(.iconOnly)
        }
        .menuStyle(.button)
        .buttonStyle(OlivineButtonStyle(.secondary, phase: snapshot.phase, large: large))
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Take a break")
    }

    @ViewBuilder
    private func primary(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        let button = Button(action: action) {
            if compact {
                Label(title, systemImage: symbol).labelStyle(.iconOnly)
            } else {
                Label(title, systemImage: symbol)
            }
        }
        .buttonStyle(OlivineButtonStyle(.primary, phase: snapshot.phase, paused: snapshot.isPaused, large: large, fill: large))
        .help(title)
        if spaceShortcut {
            button.keyboardShortcut(.space, modifiers: [])
        } else {
            button
        }
    }

    private func secondary(_ title: String, symbol: String? = nil, help: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if let symbol {
                Label(title, systemImage: symbol).labelStyle(.iconOnly)
            } else {
                Text(title)
            }
        }
        .buttonStyle(OlivineButtonStyle(.secondary, phase: snapshot.phase, large: large))
        .help(help ?? title)
        .accessibilityLabel(help ?? title)
    }
}

/// After stepping away: carry on without the time away, or count it as focus.
struct AwayActions: View {
    let session: SessionController
    var compact = false

    var body: some View {
        HStack(spacing: 6) {
            Button("Count it") { session.countAwayAsFocus() }
                .buttonStyle(OlivineButtonStyle(.secondary, large: !compact))
                .help("Count the time away as focus")
            Button {
                session.togglePause()
            } label: {
                Label("Resume", systemImage: "play.fill")
            }
            .buttonStyle(OlivineButtonStyle(.primary, large: !compact))
            .help("Resume without the time away")
        }
        .fixedSize()
    }
}
