import Foundation

/// Today's sessions. Resets at midnight.
public struct DayLedger: Codable, Sendable, Equatable {
    public private(set) var day: Date
    public private(set) var sessions: [SessionRecord]

    public init(day: Date = .now, sessions: [SessionRecord] = [], calendar: Calendar = .current) {
        self.day = calendar.startOfDay(for: day)
        self.sessions = sessions
    }

    public mutating func roll(to now: Date, calendar: Calendar = .current) {
        let start = calendar.startOfDay(for: now)
        guard start != day else { return }
        day = start
        sessions = []
    }

    public mutating func record(_ session: SessionRecord) {
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index] = session
        } else {
            sessions.append(session)
        }
    }

    public mutating func addRest(_ seconds: TimeInterval, to id: UUID) {
        guard let index = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[index].rested += seconds
    }

    public var focused: TimeInterval { sessions.reduce(0) { $0 + $1.focused } }
    public var rested: TimeInterval { sessions.reduce(0) { $0 + $1.rested } }
    public var drift: TimeInterval { sessions.reduce(0) { $0 + $1.drift } }
    public var completedCount: Int { sessions.filter { !$0.endedEarly }.count }
}
