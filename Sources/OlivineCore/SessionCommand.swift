import Foundation

/// The actions a person can take on a session. The app and the widgets both go through here,
/// so a tap on a widget behaves exactly like a click in the menu.
public enum SessionCommand: Sendable, Equatable {
    /// Starts a block of `length` (or the preferred length). Closes any break or block in progress.
    case start(length: TimeInterval? = nil)
    case togglePause
    /// +5 minutes in focus, +1 minute on a break.
    case extend
    case adjust(TimeInterval)
    case setRemaining(TimeInterval)
    /// Starts a break of `length`, or the one the block earned.
    case takeBreak(length: TimeInterval? = nil)
    case end
    /// Resumes after stepping away, counting the time away as focus.
    case countAwayAsFocus

    public func apply(to state: inout TimerState, ledger: inout DayLedger, preferences: Preferences, now: Date) {
        Self.catchUp(state: &state, ledger: &ledger, preferences: preferences, now: now)
        switch self {
        case .start(let length):
            switch state.stage {
            case .rest:
                if let result = state.endRest(at: now) { ledger.addRest(result.rested, to: result.session) }
            case .focus:
                if let record = state.endFocus(at: now), record.focused >= 60 { ledger.record(record) }
            case .idle:
                break
            }
            state.startFocus(
                intent: preferences.intent,
                intention: preferences.intention,
                length: length ?? preferences.focusLength,
                mode: preferences.driftMode,
                at: now
            )
        case .togglePause:
            state.togglePause(at: now)
        case .extend:
            state.adjust(by: state.stage == .rest ? 60 : 300, at: now)
        case .adjust(let seconds):
            state.adjust(by: seconds, at: now)
        case .setRemaining(let seconds):
            state.setRemaining(seconds, at: now)
        case .takeBreak(let length):
            guard state.stage == .focus else { return }
            let rest = length ?? preferences.restLength(
                forFocus: state.elapsed(at: now),
                longBreak: Self.longBreakDue(ledger, preferences)
            )
            if let record = state.startRest(at: now, length: rest) {
                ledger.record(record)
            }
        case .end:
            switch state.stage {
            case .focus:
                // Blocks under a minute are treated as a false start and not recorded.
                if let record = state.endFocus(at: now), record.focused >= 60 {
                    ledger.record(record)
                }
            case .rest:
                if let result = state.endRest(at: now) {
                    ledger.addRest(result.rested, to: result.session)
                }
            case .idle:
                break
            }
        case .countAwayAsFocus:
            state.cancelPause()
        }
    }

    /// Applies anything that happened on its own since the session was last saved: a strict-mode break,
    /// a break ending, or the next block starting when that's switched on.
    @discardableResult
    public static func catchUp(state: inout TimerState, ledger: inout DayLedger, preferences: Preferences, now: Date) -> [TimerState.Event] {
        ledger.roll(to: now)
        var all: [TimerState.Event] = []
        for _ in 0..<3 {
            let longBreak = longBreakDue(ledger, preferences)
            let events = state.advance(to: now) { preferences.restLength(forFocus: $0, longBreak: longBreak) }
            for case .autoRest(let record) in events {
                ledger.record(record)
            }
            all += events
            // Only roll straight into the next block if the break just ended, not after hours away.
            guard preferences.autoStartNext, events.contains(.restFinished), state.stage == .rest,
                  let end = state.stageEnd, now.timeIntervalSince(end) < 120
            else { break }
            if let result = state.endRest(at: end) {
                ledger.addRest(result.rested, to: result.session)
            }
            state.startFocus(intent: state.intent, intention: state.intention, length: state.plannedFocus, mode: preferences.driftMode, at: end)
            all.append(.autoStartedNext)
        }
        return all
    }

    public static func longBreakDue(_ ledger: DayLedger, _ preferences: Preferences) -> Bool {
        let every = preferences.longBreakEvery
        return every > 0 && (ledger.completedCount + 1) % every == 0
    }
}
