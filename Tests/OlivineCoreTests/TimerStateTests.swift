import Foundation
import Testing
@testable import OlivineCore

@Suite("Timer engine")
struct TimerStateTests {
    let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let noRest: (TimeInterval) -> TimeInterval = { _ in 5 * 60 }

    func focus(_ length: TimeInterval = 25 * 60, mode: DriftMode = .flow) -> TimerState {
        var state = TimerState()
        state.startFocus(intent: .code, intention: "Ship it", length: length, mode: mode, at: start)
        return state
    }

    @Test func countsDownFromTimestamps() {
        let state = focus()
        let now = start.addingTimeInterval(17.7 * 60)
        #expect(abs(state.remaining(at: now) - 7.3 * 60) < 0.001)
        #expect(SessionSnapshot.make(state: state, ledger: DayLedger(day: start), now: now).timeText == "07:18")
    }

    @Test func acceptsExactLengthsToTheSecond() {
        let state = focus(37 * 60 + 30)
        #expect(SessionSnapshot.make(state: state, ledger: DayLedger(day: start), now: start).timeText == "37:30")
    }

    @Test func pausingFreezesTheClock() {
        var state = focus()
        state.pause(at: start.addingTimeInterval(60))
        #expect(state.elapsed(at: start.addingTimeInterval(600)) == 60)
        state.resume(at: start.addingTimeInterval(600))
        #expect(state.elapsed(at: start.addingTimeInterval(660)) == 120)
        #expect(state.stageEnd == start.addingTimeInterval(25 * 60 + 540))
    }

    @Test func cancellingAPauseCountsTheTimeAway() {
        var state = focus()
        state.pause(at: start.addingTimeInterval(60))
        state.cancelPause()
        #expect(state.elapsed(at: start.addingTimeInterval(600)) == 600)
    }

    @Test func flowModeDriftsPastTheEndAndAnnouncesOnce() {
        var state = focus()
        let late = start.addingTimeInterval(28.2 * 60)
        #expect(state.advance(to: late, restLength: noRest) == [.reachedHorizon])
        #expect(state.advance(to: late.addingTimeInterval(5), restLength: noRest).isEmpty)
        #expect(state.isInFlow(at: late))
        let snapshot = SessionSnapshot.make(state: state, ledger: DayLedger(day: start), now: late)
        #expect(snapshot.phase == .flow)
        #expect(snapshot.timeText == "+03:12")
    }

    @Test func takingABreakRecordsTheSessionAndStartsTheBreak() throws {
        var state = focus()
        let now = start.addingTimeInterval(28.2 * 60)
        let completed = state.startRest(at: now, length: 7 * 60)
        let record = try #require(completed)
        #expect(abs(record.drift - 3.2 * 60) < 0.001)
        #expect(!record.endedEarly)
        #expect(state.stage == .rest)
        #expect(state.target == 7 * 60)
        #expect(state.restingAfter == record.id)
    }

    @Test func strictModeStartsTheBreakAtThePlannedEnd() {
        var state = focus(mode: .strict)
        let end = start.addingTimeInterval(25 * 60)
        let events = state.advance(to: end.addingTimeInterval(90)) { focused in focused / 5 }
        guard case .autoRest(let record)? = events.first else {
            Issue.record("Expected an automatic break, got \(events)")
            return
        }
        #expect(record.focused == 25 * 60)
        #expect(state.stage == .rest)
        #expect(state.target == 5 * 60)
        #expect(state.elapsed(at: end.addingTimeInterval(90)) == 90)
    }

    @Test func restFinishesOnceAndCapsRecordedRest() throws {
        var state = focus()
        let restStart = start.addingTimeInterval(25 * 60)
        state.startRest(at: restStart, length: 5 * 60)
        let later = restStart.addingTimeInterval(8 * 60)
        #expect(state.advance(to: later, restLength: noRest) == [.restFinished])
        #expect(state.advance(to: later, restLength: noRest).isEmpty)
        let ended = state.endRest(at: later)
        let result = try #require(ended)
        #expect(result.rested == 5 * 60)
        #expect(state.stage == .idle)
        #expect(state.intention == "Ship it")
    }

    @Test func adjustingReopensTheHorizon() {
        var state = focus()
        let late = start.addingTimeInterval(26 * 60)
        _ = state.advance(to: late, restLength: noRest)
        state.adjust(by: 5 * 60, at: late)
        #expect(!state.isInFlow(at: late))
        #expect(state.advance(to: start.addingTimeInterval(31 * 60), restLength: noRest) == [.reachedHorizon])
    }

    @Test func shorteningNeverLeavesLessThanThirtySeconds() {
        var state = focus()
        let now = start.addingTimeInterval(20 * 60)
        state.adjust(by: -30 * 60, at: now)
        #expect(abs(state.remaining(at: now) - 30) < 0.001)
    }

    @Test func settingTheTimeLeftIsExact() {
        var state = focus()
        let now = start.addingTimeInterval(10 * 60)
        state.setRemaining(12 * 60 + 15, at: now)
        #expect(abs(state.remaining(at: now) - (12 * 60 + 15)) < 0.001)
    }

    @Test func endingEarlyIsRecordedAsInterrupted() throws {
        var state = focus()
        let ended = state.endFocus(at: start.addingTimeInterval(17 * 60))
        let record = try #require(ended)
        #expect(record.endedEarly)
        #expect(state.stage == .idle)
    }
}

@Suite("Typed lengths")
struct DurationInputTests {
    static let valid: [(String, TimeInterval)] = [
        ("37", 2220), ("37m", 2220), ("37 min", 2220), ("1h", 3600), ("1h 15m", 4500),
        ("1h15", 4500), ("1.5h", 5400), ("90s", 90), ("45:30", 2730), ("1:15:00", 4500),
        ("2 hours and 10 minutes", 7800), ("25 MIN", 1500),
    ]

    @Test(arguments: valid)
    func parses(_ input: String, _ expected: TimeInterval) {
        #expect(DurationInput.parse(input) == expected)
    }

    @Test(arguments: ["", "soon", "12:75", "abc 5m", "-5", "1:2:3:4"])
    func rejects(_ input: String) {
        #expect(DurationInput.parse(input) == nil)
    }

    @Test func splitsALengthOffTheIntent() {
        let split = IntentText.split("Write the report 40m")
        #expect(split.text == "Write the report")
        #expect(split.length == TimeInterval(40 * 60))
        #expect(IntentText.split("Review PRs for 1h 30m").length == TimeInterval(90 * 60))
        #expect(IntentText.split("Review PRs for 1h 30m").text == "Review PRs")
    }

    @Test func leavesNumbersWithoutUnitsAlone() {
        #expect(IntentText.split("Read chapter 3").length == nil)
        #expect(IntentText.split("Draft 2 posts").text == "Draft 2 posts")
    }
}

@Suite("Ledger, snapshot and preferences")
struct LedgerTests {
    @Test func rollsOverAtMidnight() {
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 23))!
        var ledger = DayLedger(day: day, calendar: calendar)
        ledger.record(SessionRecord(intent: .code, startedAt: day, planned: 1500, focused: 1500))
        ledger.roll(to: day.addingTimeInterval(2 * 3600), calendar: calendar)
        #expect(ledger.sessions.isEmpty)
    }

    @Test func snapshotBuildsRingsForTheDay() {
        let snapshot = SessionSnapshot.sample(.focus)
        #expect(snapshot.timeText == "07:18")
        // Four past sessions: 29 (25 + 4 drift), 25, 17, 32 (25 + 7 drift), each with a break, then the forming ring.
        #expect(snapshot.bands.count == 4 + 2 + 4 + 1)
        #expect(snapshot.bands.last?.forming == true)
        #expect(snapshot.sessionsToday == 5)
    }

    @Test func samplesMatchTheMockups() {
        #expect(SessionSnapshot.sample(.flow).timeText == "+03:12")
        #expect(SessionSnapshot.sample(.rest).timeText == "04:15")
        #expect(SessionSnapshot.sample(.idle).timeText == "25:00")
    }

    @Test func idleShowsThePreferredLength() {
        var prefs = Preferences()
        prefs.focusLength = 52 * 60
        let snapshot = SessionSnapshot.make(state: TimerState(), ledger: DayLedger(), now: .now, preferences: prefs)
        #expect(snapshot.timeText == "52:00")
    }

    @Test func clockFormatting() {
        #expect(ClockText.countdown(65 * 60) == "1:05:00")
        #expect(ClockText.countdown(0.2) == "00:01")
        #expect(ClockText.duration(121 * 60) == "2h 01m")
        #expect(ClockText.duration(45 * 60) == "45m")
    }

    @Test func earnedAndFixedBreaks() {
        var prefs = Preferences()
        #expect(prefs.restLength(forFocus: 25 * 60, longBreak: false) == 5 * 60)
        #expect(prefs.restLength(forFocus: 2 * 60, longBreak: false) == 60)
        #expect(prefs.restLength(forFocus: 25 * 60, longBreak: true) == 15 * 60)
        prefs.earnedRatio = 3
        #expect(prefs.restLength(forFocus: 30 * 60, longBreak: false) == 10 * 60)
        prefs.breakMode = .fixed
        prefs.fixedBreak = 7 * 60
        #expect(prefs.restLength(forFocus: 50 * 60, longBreak: false) == 7 * 60)
    }

    @Test func presetsApplyAndAreRecognised() {
        var prefs = Preferences()
        let deep = FocusPreset.defaults[1]
        prefs.apply(deep)
        #expect(prefs.focusLength == 50 * 60)
        #expect(prefs.breakMode == .fixed)
        #expect(prefs.activePreset?.name == "Deep work")
        prefs.focusLength = 51 * 60
        #expect(prefs.activePreset == nil)
    }

    @Test func preferencesSurviveUnknownAndOlderValues() throws {
        let json = #"{"face":"sundial","focusMinutes":45}"#
        let prefs = try JSONDecoder().decode(Preferences.self, from: Data(json.utf8))
        #expect(prefs.face == .eclipse)
        #expect(prefs.focusLength == 45 * 60)
        #expect(prefs.showIsland)
        #expect(prefs.presets.count == 3)
    }
}
