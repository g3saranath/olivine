import Foundation
import Testing
@testable import OlivineCore

@Suite("Session commands")
struct SessionCommandTests {
    let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    @Test func startTakeBreakAndResumeRecordsTheWholeCycle() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        let prefs = Preferences()
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: start)
        SessionCommand.takeBreak().apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(26 * 60))
        #expect(state.stage == .rest)
        #expect(state.target == 5 * 60)
        #expect(ledger.sessions.count == 1)
        // Resuming from the break closes it out and starts the next block.
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(29 * 60))
        #expect(state.stage == .focus)
        let rested = ledger.sessions.first?.rested ?? -1
        #expect(abs(rested - 3 * 60) < 0.001, "rested was \(rested)")
    }

    @Test func startsAnExactLength() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        SessionCommand.start(length: 37 * 60 + 30).apply(to: &state, ledger: &ledger, preferences: Preferences(), now: start)
        #expect(state.target == 37 * 60 + 30)
    }

    @Test func chosenBreakLengthOverridesTheEarnedOne() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        let prefs = Preferences()
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: start)
        SessionCommand.takeBreak(length: 12 * 60).apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(25 * 60))
        #expect(state.target == 12 * 60)
    }

    @Test func restartingMidBlockKeepsWhatWasDone() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        let prefs = Preferences()
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: start)
        SessionCommand.start(length: 50 * 60).apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(10 * 60))
        #expect(ledger.sessions.count == 1)
        #expect(state.target == 50 * 60)
    }

    @Test func everyFourthCompletedSessionEarnsALongBreak() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        let prefs = Preferences()
        var now = start
        for _ in 0..<3 {
            SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: now)
            now.addTimeInterval(25 * 60)
            SessionCommand.end.apply(to: &state, ledger: &ledger, preferences: prefs, now: now)
        }
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: now)
        SessionCommand.takeBreak().apply(to: &state, ledger: &ledger, preferences: prefs, now: now.addingTimeInterval(25 * 60))
        #expect(state.target == 15 * 60)
    }

    @Test func falseStartsAreNotRecorded() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: Preferences(), now: start)
        SessionCommand.end.apply(to: &state, ledger: &ledger, preferences: Preferences(), now: start.addingTimeInterval(20))
        #expect(ledger.sessions.isEmpty)
        #expect(state.stage == .idle)
    }

    @Test func catchUpRecordsAStrictBreakThatStartedWhileAway() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        var prefs = Preferences()
        prefs.driftMode = .strict
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: start)
        let events = SessionCommand.catchUp(state: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(27 * 60))
        #expect(state.stage == .rest)
        #expect(ledger.sessions.count == 1)
        #expect(events.count == 1)
    }

    @Test func autoStartsTheNextBlockRightAfterABreak() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        var prefs = Preferences()
        prefs.autoStartNext = true
        SessionCommand.start(length: 30 * 60).apply(to: &state, ledger: &ledger, preferences: prefs, now: start)
        SessionCommand.takeBreak(length: 5 * 60).apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(30 * 60))
        let events = SessionCommand.catchUp(state: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(35 * 60 + 10))
        #expect(events.contains(.autoStartedNext))
        #expect(state.stage == .focus)
        #expect(state.target == 30 * 60)
        #expect(abs(state.elapsed(at: start.addingTimeInterval(35 * 60 + 10)) - 10) < 0.001)
    }

    @Test func doesNotAutoStartAfterLongAbsences() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        var prefs = Preferences()
        prefs.autoStartNext = true
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: start)
        SessionCommand.takeBreak(length: 5 * 60).apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(25 * 60))
        SessionCommand.catchUp(state: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(3 * 3600))
        #expect(state.stage == .rest)
    }

    @Test func countingTimeAwayResumesWithoutLosingIt() {
        var state = TimerState()
        var ledger = DayLedger(day: start)
        let prefs = Preferences()
        SessionCommand.start().apply(to: &state, ledger: &ledger, preferences: prefs, now: start)
        SessionCommand.togglePause.apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(5 * 60))
        SessionCommand.countAwayAsFocus.apply(to: &state, ledger: &ledger, preferences: prefs, now: start.addingTimeInterval(15 * 60))
        #expect(!state.isPaused)
        #expect(state.elapsed(at: start.addingTimeInterval(15 * 60)) == 15 * 60)
    }
}
