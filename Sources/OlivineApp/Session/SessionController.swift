import AppKit
import OlivineCore
import Observation
import WidgetKit

/// Owns the running session for the app: applies commands, ticks the clock, persists to the shared store,
/// notices when you step away, keeps a short undo, and stays in sync with widgets.
@MainActor
@Observable
final class SessionController {
    struct UndoEntry {
        let label: String
        let state: TimerState
        let ledger: DayLedger
    }

    struct AwayNotice: Equatable {
        let duration: TimeInterval
    }

    private(set) var state: TimerState
    private(set) var ledger: DayLedger
    private(set) var now = Date()
    /// The last ending, break or restart, undoable for a few seconds.
    private(set) var undoEntry: UndoEntry?
    /// Set when you come back after stepping away for longer than the grace period.
    private(set) var awayNotice: AwayNotice?

    var preferences: Preferences {
        didSet {
            guard preferences != oldValue else { return }
            store.preferences = preferences
            store.notifyChange()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    var snapshot: SessionSnapshot { .make(state: state, ledger: ledger, now: now, preferences: preferences) }

    @ObservationIgnored let notifier = Notifier()
    @ObservationIgnored private let store: SharedStore
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var activity: NSObjectProtocol?
    @ObservationIgnored private var undoExpiry: Task<Void, Never>?
    @ObservationIgnored private var awayStart: Date?

    init(store: SharedStore = .shared, watchesSystem: Bool = true) {
        self.store = store
        state = store.state
        ledger = store.ledger
        preferences = store.preferences
        if watchesSystem {
            observeOtherProcesses()
            observeStepAway()
        }
        tick()
        commit()
    }

    // MARK: Actions

    /// Starts a block. A length typed at the end of the intent ("Write the report 40m") wins for this block.
    func startFocus(length: TimeInterval? = nil) {
        var length = length
        let split = IntentText.split(preferences.intention)
        if let typed = split.length {
            preferences.intention = split.text
            length = length ?? typed
        }
        perform(.start(length: length), undo: state.isActive ? "Restarted" : nil)
        Task { await notifier.requestAuthorization() }
    }

    func togglePause() { perform(.togglePause) }

    /// +5m during focus, +1m during a break.
    func extend() { perform(.extend) }

    func adjust(by seconds: TimeInterval) { perform(.adjust(seconds)) }

    func setRemaining(_ seconds: TimeInterval) { perform(.setRemaining(seconds)) }

    func takeBreak(length: TimeInterval? = nil) { perform(.takeBreak(length: length), undo: "Break started") }

    /// Stops the current block or break without starting the next one.
    func endSession() { perform(.end, undo: state.stage == .rest ? "Break ended" : "Session ended") }

    func countAwayAsFocus() { perform(.countAwayAsFocus) }

    func undo() {
        guard let entry = undoEntry else { return }
        state = entry.state
        ledger = entry.ledger
        undoEntry = nil
        commit()
    }

    func setDriftMode(_ mode: DriftMode) {
        preferences.driftMode = mode
        state.setMode(mode)
        if mode == .strict, state.isInFlow(at: .now) {
            perform(.takeBreak())
        } else {
            commit()
        }
    }

    func setFace(_ face: Face) {
        preferences.face = face
    }

    private func perform(_ command: SessionCommand, undo label: String? = nil) {
        if let label, state.isActive {
            remember(label)
        }
        awayNotice = nil
        awayStart = nil
        command.apply(to: &state, ledger: &ledger, preferences: preferences, now: .now)
        commit()
    }

    private func remember(_ label: String) {
        undoEntry = UndoEntry(label: label, state: state, ledger: ledger)
        undoExpiry?.cancel()
        undoExpiry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(12))
            guard !Task.isCancelled else { return }
            self?.undoEntry = nil
        }
    }

    // MARK: Stepping away

    /// Pauses focus when the Mac locks or sleeps, so time away isn't silently counted.
    private func observeStepAway() {
        let workspace = NSWorkspace.shared.notificationCenter
        let leaving: [Notification.Name] = [
            NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
        ]
        let returning: [Notification.Name] = [
            NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification,
        ]
        for name in leaving {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.stepAway() }
            }
        }
        for name in returning {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.comeBack() }
            }
        }
        let distributed = DistributedNotificationCenter.default()
        distributed.addObserver(forName: Notification.Name("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.stepAway() }
        }
        distributed.addObserver(forName: Notification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.comeBack() }
        }
    }

    private func stepAway() {
        guard preferences.pauseWhenAway, awayStart == nil, state.stage == .focus, state.isRunning else { return }
        let now = Date.now
        awayStart = now
        state.pause(at: now)
        commit()
    }

    private func comeBack() {
        // The display can wake on the lock screen; wait until the person is actually back.
        guard let start = awayStart, !isScreenLocked else { return }
        awayStart = nil
        guard state.pausedAt == start else { return }
        let away = Date.now.timeIntervalSince(start)
        if away < preferences.awayGrace {
            state.cancelPause()
        } else {
            awayNotice = AwayNotice(duration: away)
        }
        commit()
    }

    private var isScreenLocked: Bool {
        guard let info = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return (info["CGSSessionScreenIsLocked"] as? Bool) ?? false
    }

    // MARK: Clock

    private func tick() {
        now = .now
        let events = SessionCommand.catchUp(state: &state, ledger: &ledger, preferences: preferences, now: now)
        guard !events.isEmpty else { return }
        for event in events {
            switch event {
            case .reachedHorizon, .autoStartedNext:
                if preferences.chimes { Chime.horizon() }
            case .restFinished:
                if preferences.chimes, !notifier.isAuthorized { Chime.breakOver() }
            case .autoRest:
                break
            }
        }
        commit()
    }

    private func commit() {
        now = .now
        ledger.roll(to: now)
        store.state = state
        store.ledger = ledger
        store.notifyChange()
        notifier.reschedule(for: state, chimes: preferences.chimes)
        WidgetCenter.shared.reloadAllTimelines()
        updateTicker()
    }

    /// Ticks on whole seconds while a session runs, and keeps App Nap from stretching the timer.
    private func updateTicker() {
        guard state.isRunning else {
            ticker?.cancel()
            ticker = nil
            if let activity {
                ProcessInfo.processInfo.endActivity(activity)
                self.activity = nil
            }
            return
        }
        if activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(
                options: [.userInitiatedAllowingIdleSystemSleep],
                reason: "An Olivine session is running"
            )
        }
        guard ticker == nil else { return }
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                let fraction = Date().timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1)
                try? await Task.sleep(for: .seconds(1 - fraction + 0.02))
                guard let self, !Task.isCancelled else { return }
                self.tick()
            }
        }
    }

    // MARK: Other processes

    /// Widgets change the session through App Intents in their own process; reload when they do.
    private func observeOtherProcesses() {
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer else { return }
                let controller = Unmanaged<SessionController>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in controller.reloadFromStore() }
            },
            SharedStore.changeNotification as CFString,
            nil,
            .deliverImmediately
        )
    }

    private func reloadFromStore() {
        let storedState = store.state
        let storedLedger = store.ledger
        let storedPreferences = store.preferences
        guard storedState != state || storedLedger != ledger || storedPreferences != preferences else { return }
        state = storedState
        ledger = storedLedger
        preferences = storedPreferences
        now = .now
        notifier.reschedule(for: state, chimes: preferences.chimes)
        updateTicker()
    }
}

/// Human phrasing for lengths.
enum LengthWords {
    /// "14 min", "1 h 5 min".
    static func minutes(_ seconds: TimeInterval) -> String {
        let total = max(1, Int((seconds / 60).rounded()))
        return total >= 60 ? "\(total / 60) h \(total % 60) min" : "\(total) min"
    }

    /// "25m", "1h 30m", or "25:30" when there are seconds.
    static func short(_ seconds: TimeInterval) -> String {
        guard seconds.truncatingRemainder(dividingBy: 60) == 0 else { return ClockText.countUp(seconds) }
        let minutes = Int(seconds / 60)
        if minutes < 60 { return "\(minutes)m" }
        return minutes % 60 == 0 ? "\(minutes / 60)h" : "\(minutes / 60)h \(minutes % 60)m"
    }

    /// "40-minute", "1 h 15 min".
    static func block(_ seconds: TimeInterval) -> String {
        let minutes = seconds / 60
        return minutes == minutes.rounded() && minutes < 60 ? "\(Int(minutes))-minute" : ClockText.countUp(seconds)
    }
}
