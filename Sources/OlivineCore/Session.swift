import Foundation

public enum IntentTag: String, CaseIterable, Codable, Sendable, Identifiable {
    case code
    case write
    case design
    case read

    public var id: String { rawValue }
    public var displayName: String { rawValue.capitalized }
}

public enum DriftMode: String, CaseIterable, Codable, Sendable, Identifiable {
    /// Past the planned end the clock keeps counting and rest keeps banking.
    case flow
    /// At the planned end the break starts on its own.
    case strict

    public var id: String { rawValue }
    public var displayName: String { self == .flow ? "Flow" : "Strict" }
}

/// One focus block, as recorded in the day's ledger.
public struct SessionRecord: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var intent: IntentTag
    public var intention: String
    public var startedAt: Date
    public var planned: TimeInterval
    public var focused: TimeInterval
    public var rested: TimeInterval
    public var endedEarly: Bool

    public init(
        id: UUID = UUID(),
        intent: IntentTag,
        intention: String = "",
        startedAt: Date,
        planned: TimeInterval,
        focused: TimeInterval,
        rested: TimeInterval = 0,
        endedEarly: Bool = false
    ) {
        self.id = id
        self.intent = intent
        self.intention = intention
        self.startedAt = startedAt
        self.planned = planned
        self.focused = focused
        self.rested = rested
        self.endedEarly = endedEarly
    }

    /// Minutes focused past the planned end.
    public var drift: TimeInterval { max(0, focused - planned) }
}
