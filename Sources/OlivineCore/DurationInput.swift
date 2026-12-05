import Foundation

/// Reads a length the way a person types it.
public enum DurationInput {
    /// "37" (minutes), "37m", "1h 15m", "1h15", "1.5h", "90s", "45:30" (min:sec), "1:15:00" (h:min:sec).
    public static func parse(_ raw: String) -> TimeInterval? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !text.isEmpty else { return nil }

        if text.contains(":") {
            let parts = text.split(separator: ":", omittingEmptySubsequences: false)
                .map { Int($0.trimmingCharacters(in: .whitespaces)) }
            guard parts.allSatisfy({ $0 != nil }) else { return nil }
            let n = parts.compactMap { $0 }
            switch n.count {
            case 2 where n[1] < 60:
                return TimeInterval(n[0] * 60 + n[1])
            case 3 where n[1] < 60 && n[2] < 60:
                return TimeInterval(n[0] * 3600 + n[1] * 60 + n[2])
            default:
                return nil
            }
        }

        if let minutes = Double(text), minutes > 0 {
            return minutes * 60
        }

        // "1h20" — hours followed by bare minutes.
        if let match = text.wholeMatch(of: #/(\d+)\s*h(?:ours?|rs?)?\s*(\d+)/#) {
            return TimeInterval((Int(match.output.1) ?? 0) * 3600 + (Int(match.output.2) ?? 0) * 60)
        }

        let unit = #/(\d+(?:\.\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)\b/#
        var total: TimeInterval = 0
        var found = false
        for match in text.matches(of: unit) {
            guard let value = Double(match.output.1) else { return nil }
            found = true
            switch match.output.2.first {
            case "h": total += value * 3600
            case "m": total += value * 60
            default: total += value
            }
        }
        // Anything left besides separators means it wasn't a length.
        let leftover = text.replacing(unit, with: "")
            .replacingOccurrences(of: "and", with: "")
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ",")))
        guard found, leftover.isEmpty, total > 0 else { return nil }
        return total
    }
}

/// Lets a length ride along with what you're working on: "Write the report 40m".
public enum IntentText {
    /// Splits a trailing length off the text. Only lengths with a unit count, so "Read chapter 3" stays intact.
    public static func split(_ raw: String) -> (text: String, length: TimeInterval?) {
        let pattern = #/^(.*?)(?:\s+(?:for|in))?\s+((?:\d+(?:\.\d+)?\s*(?:hours?|hrs?|h|minutes?|mins?|m)\s*)+)$/#.ignoresCase()
        guard let match = raw.trimmingCharacters(in: .whitespaces).wholeMatch(of: pattern),
              let length = DurationInput.parse(String(match.output.2))
        else { return (raw, nil) }
        return (String(match.output.1).trimmingCharacters(in: .whitespaces), length)
    }
}
