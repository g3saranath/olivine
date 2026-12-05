import Foundation

public enum ClockText {
    /// Counts down in whole seconds, rounding up so the display reaches 00:00 exactly at the end.
    public static func countdown(_ seconds: TimeInterval) -> String {
        format(Int(max(0, seconds).rounded(.up)))
    }

    public static func countUp(_ seconds: TimeInterval) -> String {
        format(Int(max(0, seconds).rounded(.down)))
    }

    /// "2h 01m", "45m".
    public static func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(max(0, seconds) / 60)
        return minutes >= 60 ? String(format: "%dh %02dm", minutes / 60, minutes % 60) : "\(minutes)m"
    }

    static func format(_ total: Int) -> String {
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}

/// One ring in the Growth rings face: a session's focus, its drift, or its break.
public struct RingBand: Sendable, Equatable {
    public enum Kind: String, Sendable {
        case focus
        case drift
        case rest
    }

    public var kind: Kind
    public var minutes: Double
    /// How much of the ring is drawn, for the one still forming.
    public var fraction: Double
    public var forming: Bool

    public init(kind: Kind, minutes: Double, fraction: Double = 1, forming: Bool = false) {
        self.kind = kind
        self.minutes = minutes
        self.fraction = fraction
        self.forming = forming
    }
}

/// Everything a face, widget or menu needs to draw the session at one instant.
public struct SessionSnapshot: Sendable, Equatable {
    public enum Phase: String, Sendable, CaseIterable {
        case idle
        case focus
        case flow
        case rest
    }

    public var phase: Phase
    public var isPaused: Bool
    /// 0...1 through the current stage.
    public var progress: Double
    public var remaining: TimeInterval
    public var drift: TimeInterval
    public var stageTarget: TimeInterval
    public var plannedFocus: TimeInterval
    public var bankedRest: TimeInterval
    public var stageEnd: Date?
    public var intent: IntentTag
    public var intention: String
    public var bands: [RingBand]
    public var todayFocused: TimeInterval
    public var todayRested: TimeInterval
    public var todayDrift: TimeInterval
    public var sessionsToday: Int

    public var timeText: String {
        switch phase {
        case .idle: ClockText.countdown(plannedFocus)
        case .flow: "+" + ClockText.countUp(drift)
        case .focus, .rest: ClockText.countdown(remaining)
        }
    }

    public var driftMinutes: Double { drift / 60 }
    public var restFinished: Bool { phase == .rest && remaining <= 0 }

    public static func make(state: TimerState, ledger: DayLedger, now: Date, preferences: Preferences = Preferences()) -> SessionSnapshot {
        let drift = state.drift(at: now)
        let phase: Phase = switch state.stage {
        case .idle: .idle
        case .focus: state.isInFlow(at: now) ? .flow : .focus
        case .rest: .rest
        }
        let bankedRest: TimeInterval = switch state.stage {
        case .focus: preferences.bankedRest(forFocus: state.elapsed(at: now))
        case .rest: state.target
        case .idle: 0
        }

        var bands: [RingBand] = []
        for session in ledger.sessions {
            bands.append(RingBand(kind: .focus, minutes: min(session.focused, session.planned) / 60))
            if session.drift > 0 { bands.append(RingBand(kind: .drift, minutes: session.drift / 60)) }
            if session.rested > 0 { bands.append(RingBand(kind: .rest, minutes: session.rested / 60)) }
        }
        var currentFocus: TimeInterval = 0
        switch state.stage {
        case .focus:
            currentFocus = state.elapsed(at: now)
            if drift > 0 {
                bands.append(RingBand(kind: .focus, minutes: state.target / 60))
                bands.append(RingBand(kind: .drift, minutes: drift / 60, forming: true))
            } else {
                bands.append(RingBand(kind: .focus, minutes: state.target / 60, fraction: state.progress(at: now), forming: true))
            }
        case .rest:
            bands.append(RingBand(kind: .rest, minutes: state.target / 60, fraction: state.progress(at: now), forming: true))
        case .idle:
            break
        }

        return SessionSnapshot(
            phase: phase,
            isPaused: state.isPaused,
            progress: state.progress(at: now),
            remaining: state.remaining(at: now),
            drift: drift,
            stageTarget: state.target,
            plannedFocus: state.stage == .idle ? preferences.focusLength : state.plannedFocus,
            bankedRest: bankedRest,
            stageEnd: state.stageEnd,
            intent: state.intent,
            intention: state.intention,
            bands: bands,
            todayFocused: ledger.focused + currentFocus,
            todayRested: ledger.rested,
            todayDrift: ledger.drift + drift,
            sessionsToday: ledger.sessions.count + (state.stage == .focus ? 1 : 0)
        )
    }

    /// A representative moment for previews, the Settings picker and widget placeholders.
    public static func sample(_ phase: Phase, now: Date = .now) -> SessionSnapshot {
        var ledger = DayLedger(day: now)
        let base = now.addingTimeInterval(-3 * 3600)
        for (index, minutes) in [(29.0, 5.0), (25, 5), (17, 3), (32, 6)].enumerated() {
            ledger.record(SessionRecord(
                intent: .code,
                startedAt: base.addingTimeInterval(Double(index) * 40 * 60),
                planned: 25 * 60,
                focused: minutes.0 * 60,
                rested: minutes.1 * 60,
                endedEarly: minutes.0 < 25
            ))
        }
        var state = TimerState()
        switch phase {
        case .idle:
            break
        case .focus:
            state.startFocus(intent: .code, intention: "", length: 25 * 60, mode: .flow, at: now.addingTimeInterval(-17.7 * 60))
        case .flow:
            state.startFocus(intent: .code, intention: "", length: 25 * 60, mode: .flow, at: now.addingTimeInterval(-28.2 * 60))
        case .rest:
            state.startFocus(intent: .code, intention: "", length: 25 * 60, mode: .flow, at: now.addingTimeInterval(-28.2 * 60 - 45))
            if let record = state.startRest(at: now.addingTimeInterval(-45), length: 5 * 60) {
                ledger.record(record)
            }
        }
        return make(state: state, ledger: ledger, now: now)
    }
}
