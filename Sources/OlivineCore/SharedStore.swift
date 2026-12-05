import Foundation

/// Persists the session, ledger and preferences where both the app and its widgets can read them,
/// and signals other processes when they change.
public final class SharedStore: @unchecked Sendable {
    /// Builds made in Xcode set `OlivineAppGroup` in Info.plist (app and widget) to share an App Group.
    public static let suiteName = Bundle.main.object(forInfoDictionaryKey: "OlivineAppGroup") as? String ?? "app.olivine.shared"
    public static let changeNotification = "app.olivine.changed"
    public static let shared = SharedStore()

    private enum Key: String {
        case state
        case ledger
        case preferences
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: Self.suiteName) ?? .standard
    }

    public var state: TimerState {
        get { load(.state) ?? TimerState() }
        set { save(newValue, .state) }
    }

    public var ledger: DayLedger {
        get { load(.ledger) ?? DayLedger() }
        set { save(newValue, .ledger) }
    }

    public var preferences: Preferences {
        get { load(.preferences) ?? Preferences() }
        set { save(newValue, .preferences) }
    }

    /// Tells other processes (widgets, the app) to reload.
    public func notifyChange() {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(Self.changeNotification as CFString),
            nil, nil, true
        )
    }

    private func load<T: Decodable>(_ key: Key) -> T? {
        guard let data = defaults.data(forKey: key.rawValue) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, _ key: Key) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key.rawValue)
    }
}
