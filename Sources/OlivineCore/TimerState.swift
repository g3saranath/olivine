import Foundation

/// The running session. Every value is derived from timestamps rather than a ticking counter,
/// so the app, its widgets and a sleeping Mac always agree on the time.
public struct TimerState: Codable, Sendable, Equatable {
    public enum Stage: String, Codable, Sendable {
        case idle
        case focus
        case rest
    }

    public enum Event: Equatable, Sendable {
        /// Flow mode passed the planned end; rest keeps banking.
        case reachedHorizon
        /// Strict mode ended the block and started the break.
        case autoRest(SessionRecord)
        /// The break is over.
        case restFinished
        /// A break ended and the next block started on its own.
        case autoStartedNext
    }

    public private(set) var stage: Stage = .idle
    public private(set) var sessionID: UUID?
    public private(set) var intent: IntentTag = .code
    public private(set) var intention = ""
    public private(set) var mode: DriftMode = .flow
    /// Planned length of the current stage.
    public private(set) var planned: TimeInterval = 25 * 60
    /// Planned length of the focus block, kept through the break for labels.
    public private(set) var plannedFocus: TimeInterval = 25 * 60
    /// Time added or removed while running.
    public private(set) var extra: TimeInterval = 0
    public private(set) var stageStart: Date?
    public private(set) var pausedTotal: TimeInterval = 0
    public private(set) var pausedAt: Date?
    /// The session the current break belongs to.
    public private(set) var restingAfter: UUID?
    private var horizonAnnounced = false
    private var restEndAnnounced = false

    public init() {}

    // MARK: Derived values

    public var isActive: Bool { stage != .idle }
    public var isPaused: Bool { pausedAt != nil }
    public var isRunning: Bool { isActive && !isPaused }
    public var target: TimeInterval { planned + extra }

    public func elapsed(at now: Date) -> TimeInterval {
        guard let stageStart else { return 0 }
        let reference = pausedAt ?? now
        return max(0, reference.timeIntervalSince(stageStart) - pausedTotal)
    }

    public func remaining(at now: Date) -> TimeInterval {
        target - elapsed(at: now)
    }

    public func progress(at now: Date) -> Double {
        guard target > 0 else { return 0 }
        return min(1, max(0, elapsed(at: now) / target))
    }

    /// Time focused past the planned end.
    public func drift(at now: Date) -> TimeInterval {
        stage == .focus ? max(0, -remaining(at: now)) : 0
    }

    public func isInFlow(at now: Date) -> Bool {
        stage == .focus && mode == .flow && remaining(at: now) <= 0
    }

    /// When the current stage reaches its planned end, if the clock is running.
    public var stageEnd: Date? {
        guard isRunning, let stageStart else { return nil }
        return stageStart.addingTimeInterval(pausedTotal + target)
    }

    // MARK: Transitions

    public mutating func startFocus(intent: IntentTag, intention: String, length: TimeInterval, mode: DriftMode, at now: Date) {
        var next = TimerState()
        next.stage = .focus
        next.sessionID = UUID()
        next.intent = intent
        next.intention = intention
        next.mode = mode
        next.planned = max(60, length)
        next.plannedFocus = next.planned
        next.stageStart = now
        self = next
    }

    public mutating func pause(at now: Date) {
        guard isActive, pausedAt == nil else { return }
        pausedAt = now
    }

    public mutating func resume(at now: Date) {
        guard let pausedAt else { return }
        pausedTotal += max(0, now.timeIntervalSince(pausedAt))
        self.pausedAt = nil
    }

    public mutating func togglePause(at now: Date) {
        if isPaused { resume(at: now) } else { pause(at: now) }
    }

    /// Resumes as if the pause never happened: the paused time counts.
    public mutating func cancelPause() {
        pausedAt = nil
    }

    public mutating func setMode(_ mode: DriftMode) {
        self.mode = mode
    }

    /// Lengthens or shortens the current stage. Shortening never leaves less than 30 seconds.
    public mutating func adjust(by seconds: TimeInterval, at now: Date) {
        guard isActive else { return }
        var newTarget = target + seconds
        if seconds < 0 {
            newTarget = max(newTarget, min(target, elapsed(at: now) + 30))
        }
        extra = newTarget - planned
        reopenHorizon(at: now)
    }

    /// Sets exactly how much of the current stage is left (at least 30 seconds).
    public mutating func setRemaining(_ seconds: TimeInterval, at now: Date) {
        guard isActive else { return }
        extra = elapsed(at: now) + max(30, seconds) - planned
        reopenHorizon(at: now)
    }

    /// Ends the focus block and starts a break of `length`. Returns the completed session.
    @discardableResult
    public mutating func startRest(at now: Date, length: TimeInterval) -> SessionRecord? {
        guard stage == .focus else { return nil }
        let record = completedRecord(at: now)
        var next = carryingContext()
        next.stage = .rest
        next.planned = max(60, length)
        next.stageStart = now
        next.restingAfter = record.id
        self = next
        return record
    }

    /// Stops the focus block without a break.
    @discardableResult
    public mutating func endFocus(at now: Date) -> SessionRecord? {
        guard stage == .focus else { return nil }
        let record = completedRecord(at: now)
        self = carryingContext()
        return record
    }

    /// Ends the break. Returns the session it belonged to and how long it lasted, capped at the planned break.
    @discardableResult
    public mutating func endRest(at now: Date) -> (session: UUID, rested: TimeInterval)? {
        guard stage == .rest else { return nil }
        let rested = min(elapsed(at: now), target)
        let owner = restingAfter
        self = carryingContext()
        return owner.map { ($0, rested) }
    }

    /// Applies anything that should happen on its own by `now`.
    /// - Parameter restLength: The break earned by a block of the given length, for strict mode.
    public mutating func advance(to now: Date, restLength: (TimeInterval) -> TimeInterval) -> [Event] {
        var events: [Event] = []
        if stage == .focus, mode == .strict, let end = stageEnd, now >= end,
           let record = startRest(at: end, length: restLength(elapsed(at: end))) {
            events.append(.autoRest(record))
        }
        guard let end = stageEnd, now >= end else { return events }
        switch stage {
        case .focus where !horizonAnnounced:
            horizonAnnounced = true
            events.append(.reachedHorizon)
        case .rest where !restEndAnnounced:
            restEndAnnounced = true
            events.append(.restFinished)
        default:
            break
        }
        return events
    }

    private mutating func reopenHorizon(at now: Date) {
        if remaining(at: now) > 0 {
            horizonAnnounced = false
            restEndAnnounced = false
        }
    }

    private func completedRecord(at now: Date) -> SessionRecord {
        let focused = elapsed(at: now)
        return SessionRecord(
            id: sessionID ?? UUID(),
            intent: intent,
            intention: intention,
            startedAt: stageStart ?? now,
            planned: target,
            focused: focused,
            endedEarly: focused + 1 < target
        )
    }

    private func carryingContext() -> TimerState {
        var next = TimerState()
        next.intent = intent
        next.intention = intention
        next.mode = mode
        next.plannedFocus = plannedFocus
        next.planned = plannedFocus
        return next
    }
}
