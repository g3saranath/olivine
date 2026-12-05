import OlivineCore
import Foundation

/// The short line under each face, written in sentence case.
public enum FaceCaption {
    public static func text(for face: Face, _ snapshot: SessionSnapshot) -> String {
        if snapshot.isPaused { return "Paused" }
        let whole = Int(max(0, snapshot.remaining) / 60)
        let left = whole >= 1 ? minutesText(whole) : "under a minute"
        let leftCapitalized = whole >= 1 ? left : "Under a minute"
        let banked = Int(snapshot.bankedRest / 60)
        switch (face, snapshot.phase) {
        case (.growthRings, _):
            return ringsCaption(snapshot)
        case (.tide, .idle):
            return "Ready\nto fill"
        case (_, .idle):
            return "Ready when you are"
        case (.eclipse, .focus):
            return "Totality in \(left)"
        case (.eclipse, .flow):
            return "Totality. You’re in flow."
        case (.eclipse, .rest):
            return snapshot.restFinished ? "The light is back" : "The light returns at \(clock(snapshot.stageEnd))"
        case (.tide, .focus):
            return "\(leftCapitalized)\nto the brim"
        case (.tide, .flow):
            return "Brimming over,\n\(banked) min banked"
        case (.tide, .rest):
            return snapshot.restFinished ? "Empty again.\nReady when you are" : "Draining your\nearned rest"
        case (.dotMatrix, .focus):
            let total = Int((snapshot.stageTarget / 60).rounded())
            let lit = min(total, Int((snapshot.stageTarget - snapshot.remaining) / 60))
            return "\(lit) of \(total) minutes lit"
        case (.dotMatrix, .flow):
            return "Spilling into the sixth column"
        case (.dotMatrix, .rest):
            return snapshot.restFinished ? "Ready when you are" : "Each dot is \(Int(snapshot.stageTarget / 25)) seconds"
        case (.ascent, .focus):
            return "\(leftCapitalized) to the summit"
        case (.ascent, .flow):
            return "Walking the ridge"
        case (.ascent, .rest):
            return snapshot.restFinished ? "Back at base camp" : "Down into the valley"
        }
    }

    /// What VoiceOver reads for a face.
    public static func spoken(for face: Face, _ snapshot: SessionSnapshot) -> String {
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.hour, .minute, .second]
        let say = { (seconds: TimeInterval) in formatter.string(from: max(0, seconds).rounded()) ?? "" }
        let status: String = switch snapshot.phase {
        case .idle: "Ready. \(say(snapshot.plannedFocus)) block"
        case .focus: "Focus. \(say(snapshot.remaining)) left"
        case .flow: "Flow. \(say(snapshot.drift)) past the planned end"
        case .rest: snapshot.restFinished ? "Break finished" : "Break. \(say(snapshot.remaining)) left"
        }
        let paused = snapshot.isPaused ? ". Paused" : ""
        return "\(face.displayName) face. \(status)\(paused)"
    }

    private static func ringsCaption(_ snapshot: SessionSnapshot) -> String {
        let rings = snapshot.sessionsToday
        switch snapshot.phase {
        case .idle: return rings == 0 ? "Your first ring starts with a session" : "\(rings) \(rings == 1 ? "ring" : "rings") today"
        case .focus, .flow: return rings <= 1 ? "Your first ring is forming" : "\(rings) rings, one still forming"
        case .rest: return "An olive line is forming"
        }
    }

    private static func minutesText(_ minutes: Int) -> String {
        minutes == 1 ? "1 minute" : "\(minutes) minutes"
    }

    private static func clock(_ date: Date?) -> String {
        guard let date else { return "soon" }
        return date.formatted(date: .omitted, time: .shortened)
    }
}
