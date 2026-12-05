import Foundation

public enum MenuBarStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case iconAndTime
    case iconOnly
    case timeOnly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .iconAndTime: "Icon and time"
        case .iconOnly: "Icon only"
        case .timeOnly: "Time only"
        }
    }
}

public enum AmbientMotion: String, CaseIterable, Codable, Sendable, Identifiable {
    case subtle
    case off

    public var id: String { rawValue }
    public var displayName: String { self == .subtle ? "Subtle" : "Off" }
}

public enum BreakMode: String, CaseIterable, Codable, Sendable, Identifiable {
    /// The break grows with the focus you actually did.
    case earned
    /// Always the same length.
    case fixed

    public var id: String { rawValue }
}

/// A named focus/break pair, such as Classic 25 · 5.
public struct FocusPreset: Codable, Sendable, Identifiable, Equatable, Hashable {
    public var id: UUID
    public var name: String
    public var focus: TimeInterval
    /// nil means an earned break.
    public var rest: TimeInterval?

    public init(id: UUID = UUID(), name: String, focus: TimeInterval, rest: TimeInterval?) {
        self.id = id
        self.name = name
        self.focus = focus
        self.rest = rest
    }

    public static let defaults: [FocusPreset] = [
        FocusPreset(name: "Classic", focus: 25 * 60, rest: nil),
        FocusPreset(name: "Deep work", focus: 50 * 60, rest: 10 * 60),
        FocusPreset(name: "Sprint", focus: 15 * 60, rest: 3 * 60),
    ]
}

public struct Preferences: Codable, Sendable, Equatable {
    public static let focusRange: ClosedRange<TimeInterval> = 60...(4 * 3600)
    public static let breakRange: ClosedRange<TimeInterval> = 60...(2 * 3600)

    public var face: Face = .default
    public var showIsland = true
    public var showPill = false
    public var menuBarStyle: MenuBarStyle = .iconAndTime
    public var ambientMotion: AmbientMotion = .subtle
    /// The length of the next focus block, to the second.
    public var focusLength: TimeInterval = 25 * 60
    public var driftMode: DriftMode = .flow
    public var breakMode: BreakMode = .earned
    /// Minutes of focus that earn one minute of rest.
    public var earnedRatio = 5
    public var fixedBreak: TimeInterval = 5 * 60
    /// Every Nth completed session earns a long break (three times as long). 0 turns it off.
    public var longBreakEvery = 4
    public var autoStartNext = false
    public var pauseWhenAway = true
    /// Time away shorter than this still counts as focus.
    public var awayGrace: TimeInterval = 120
    public var globalShortcuts = true
    public var presets: [FocusPreset] = FocusPreset.defaults
    public var chimes = true
    public var intent: IntentTag = .code
    public var intention = ""

    public init() {}

    /// The break a block of `focused` seconds earns under these settings.
    public func restLength(forFocus focused: TimeInterval, longBreak: Bool) -> TimeInterval {
        let base: TimeInterval = switch breakMode {
        case .fixed: fixedBreak
        case .earned: TimeInterval(max(1, Int(focused / TimeInterval(max(1, earnedRatio) * 60))) * 60)
        }
        return base * (longBreak ? 3 : 1)
    }

    /// Rest banked so far, for display: whole earned minutes, or the fixed break.
    public func bankedRest(forFocus focused: TimeInterval) -> TimeInterval {
        switch breakMode {
        case .fixed: fixedBreak
        case .earned: TimeInterval(Int(focused / TimeInterval(max(1, earnedRatio) * 60)) * 60)
        }
    }

    /// The preset these settings currently match, if any.
    public var activePreset: FocusPreset? {
        presets.first { preset in
            abs(preset.focus - focusLength) < 1 && (preset.rest == nil
                ? breakMode == .earned
                : breakMode == .fixed && abs((preset.rest ?? 0) - fixedBreak) < 1)
        }
    }

    public mutating func apply(_ preset: FocusPreset) {
        focusLength = preset.focus
        if let rest = preset.rest {
            breakMode = .fixed
            fixedBreak = rest
        } else {
            breakMode = .earned
        }
    }

    private enum LegacyKeys: String, CodingKey {
        case focusMinutes
    }

    // Missing or unknown values fall back to defaults, so older saved preferences keep loading.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Preferences()
        face = c.value(.face, default: d.face)
        showIsland = c.value(.showIsland, default: d.showIsland)
        showPill = c.value(.showPill, default: d.showPill)
        menuBarStyle = c.value(.menuBarStyle, default: d.menuBarStyle)
        ambientMotion = c.value(.ambientMotion, default: d.ambientMotion)
        if let length = try? c.decodeIfPresent(TimeInterval.self, forKey: .focusLength) {
            focusLength = length
        } else if let legacy = try? decoder.container(keyedBy: LegacyKeys.self),
                  let minutes = try? legacy.decodeIfPresent(Int.self, forKey: .focusMinutes) {
            focusLength = TimeInterval(minutes * 60)
        }
        focusLength = min(max(focusLength, Self.focusRange.lowerBound), Self.focusRange.upperBound)
        driftMode = c.value(.driftMode, default: d.driftMode)
        breakMode = c.value(.breakMode, default: d.breakMode)
        earnedRatio = c.value(.earnedRatio, default: d.earnedRatio)
        fixedBreak = c.value(.fixedBreak, default: d.fixedBreak)
        longBreakEvery = c.value(.longBreakEvery, default: d.longBreakEvery)
        autoStartNext = c.value(.autoStartNext, default: d.autoStartNext)
        pauseWhenAway = c.value(.pauseWhenAway, default: d.pauseWhenAway)
        awayGrace = c.value(.awayGrace, default: d.awayGrace)
        globalShortcuts = c.value(.globalShortcuts, default: d.globalShortcuts)
        presets = c.value(.presets, default: d.presets)
        chimes = c.value(.chimes, default: d.chimes)
        intent = c.value(.intent, default: d.intent)
        intention = c.value(.intention, default: d.intention)
    }
}

extension KeyedDecodingContainer {
    func value<T: Decodable>(_ key: Key, default fallback: T) -> T {
        ((try? decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}
