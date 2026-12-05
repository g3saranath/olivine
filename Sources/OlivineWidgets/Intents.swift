import AppIntents
import OlivineCore
import WidgetKit

/// The face a widget wears. Leaving it empty follows the face chosen in Settings.
public enum FaceOption: String, AppEnum {
    case eclipse
    case tide
    case dotMatrix
    case growthRings
    case ascent

    public static var typeDisplayRepresentation: TypeDisplayRepresentation { "Face" }

    public static var caseDisplayRepresentations: [FaceOption: DisplayRepresentation] {
        [
            .eclipse: "Eclipse",
            .tide: "Tide",
            .dotMatrix: "Dot matrix",
            .growthRings: "Growth rings",
            .ascent: "Ascent",
        ]
    }

    var face: Face { Face(rawValue: rawValue) ?? .default }
}

public enum WidgetContent: String, AppEnum {
    case session
    case today

    public static var typeDisplayRepresentation: TypeDisplayRepresentation { "Show" }

    public static var caseDisplayRepresentations: [WidgetContent: DisplayRepresentation] {
        [.session: "Current session", .today: "Today"]
    }
}

/// What appears in the standard Edit Widget panel.
public struct OlivineConfigurationIntent: WidgetConfigurationIntent {
    public static var title: LocalizedStringResource { "Olivine" }
    public static var description: IntentDescription { "Choose the face and what this widget shows." }

    @Parameter(title: "Face")
    public var face: FaceOption?

    @Parameter(title: "Show", default: .session)
    public var content: WidgetContent

    public init() {}
}

// MARK: Interactive buttons

/// Runs a command against the shared session from the widget's process, then tells the app and timelines.
enum SessionCommandRunner {
    static func run(_ command: SessionCommand) {
        let store = SharedStore.shared
        var state = store.state
        var ledger = store.ledger
        command.apply(to: &state, ledger: &ledger, preferences: store.preferences, now: .now)
        store.state = state
        store.ledger = ledger
        store.notifyChange()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

public struct StartFocusIntent: AppIntent {
    public static var title: LocalizedStringResource { "Start focus" }
    public init() {}
    public func perform() async throws -> some IntentResult {
        SessionCommandRunner.run(.start())
        return .result()
    }
}

public struct TogglePauseIntent: AppIntent {
    public static var title: LocalizedStringResource { "Pause or resume" }
    public init() {}
    public func perform() async throws -> some IntentResult {
        SessionCommandRunner.run(.togglePause)
        return .result()
    }
}

public struct ExtendIntent: AppIntent {
    public static var title: LocalizedStringResource { "Add time" }
    public init() {}
    public func perform() async throws -> some IntentResult {
        SessionCommandRunner.run(.extend)
        return .result()
    }
}

public struct TakeBreakIntent: AppIntent {
    public static var title: LocalizedStringResource { "Take a break" }
    public init() {}
    public func perform() async throws -> some IntentResult {
        SessionCommandRunner.run(.takeBreak())
        return .result()
    }
}

public struct EndSessionIntent: AppIntent {
    public static var title: LocalizedStringResource { "End session" }
    public init() {}
    public func perform() async throws -> some IntentResult {
        SessionCommandRunner.run(.end)
        return .result()
    }
}
