import AppIntents
import OlivineCore
import OlivineUI
import SwiftUI
import WidgetKit

public struct OlivineEntry: TimelineEntry {
    public let date: Date
    let snapshot: SessionSnapshot
    let state: TimerState
    let face: Face
    let content: WidgetContent
}

struct OlivineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> OlivineEntry {
        OlivineEntry(date: .now, snapshot: .sample(.focus), state: TimerState(), face: .default, content: .session)
    }

    func snapshot(for configuration: OlivineConfigurationIntent, in context: Context) async -> OlivineEntry {
        if context.isPreview {
            return OlivineEntry(date: .now, snapshot: .sample(.focus), state: TimerState(), face: face(for: configuration, fallback: .default), content: configuration.content)
        }
        return entries(for: configuration, from: .now, count: 1)[0]
    }

    func timeline(for configuration: OlivineConfigurationIntent, in context: Context) async -> Timeline<OlivineEntry> {
        let running = SharedStore.shared.state.isRunning
        // While running, redraw the artwork each minute; the countdown text ticks on its own.
        let entries = entries(for: configuration, from: .now, count: running ? 30 : 1)
        return Timeline(entries: entries, policy: running ? .atEnd : .never)
    }

    private func entries(for configuration: OlivineConfigurationIntent, from start: Date, count: Int) -> [OlivineEntry] {
        let store = SharedStore.shared
        let preferences = store.preferences
        let face = face(for: configuration, fallback: preferences.face)
        return (0..<count).map { index in
            let date = start.addingTimeInterval(Double(index) * 60)
            var state = store.state
            var ledger = store.ledger
            // Project what will have happened by this entry, without saving it.
            SessionCommand.catchUp(state: &state, ledger: &ledger, preferences: preferences, now: date)
            return OlivineEntry(
                date: date,
                snapshot: .make(state: state, ledger: ledger, now: date, preferences: preferences),
                state: state,
                face: face,
                content: configuration.content
            )
        }
    }

    private func face(for configuration: OlivineConfigurationIntent, fallback: Face) -> Face {
        configuration.content == .today ? .growthRings : (configuration.face?.face ?? fallback)
    }
}

public struct OlivineTimerWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "OlivineTimer", intent: OlivineConfigurationIntent.self, provider: OlivineProvider()) { entry in
            OlivineWidgetView(entry: entry)
        }
        .configurationDisplayName("Olivine")
        .description("Your session at a glance, in the face you choose.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

/// Add `@main struct Widgets: WidgetBundle { var body: some Widget { OlivineTimerWidget() } }`
/// in the Xcode widget extension target.
public struct OlivineWidgetBundle: WidgetBundle {
    public init() {}
    public var body: some Widget { OlivineTimerWidget() }
}

struct OlivineWidgetView: View {
    let entry: OlivineEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.olivine) private var tokens

    private var snapshot: SessionSnapshot { entry.snapshot }
    private var showsToday: Bool { entry.content == .today }

    var body: some View {
        Group {
            switch family {
            case .systemSmall: small
            case .systemMedium: medium
            default: large
            }
        }
        .containerBackground(for: .widget) { tokens.plateGradient }
    }

    private var small: some View {
        VStack(spacing: 6) {
            FaceView(face: entry.face, snapshot: snapshot, style: .bare, motion: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack {
                time.font(.system(size: 22, weight: .semibold, design: .rounded)).monospacedDigit()
                Spacer(minLength: 4)
                if !showsToday { primaryButton(iconOnly: true) }
            }
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            FaceView(face: entry.face, snapshot: snapshot, style: .bare, motion: false)
                .frame(width: 128, height: 128)
            VStack(alignment: .leading, spacing: 5) {
                if showsToday {
                    Text("TODAY").font(.system(size: 10.5, weight: .bold)).tracking(1.1).foregroundStyle(tokens.ink2)
                } else {
                    Eyebrow(snapshot.phase, paused: snapshot.isPaused, text: "\(snapshot.label) · \(snapshot.intent.displayName)", size: 10)
                }
                time.font(.system(size: 36, weight: .semibold)).monospacedDigit()
                Text(FaceCaption.text(for: entry.face, snapshot).replacingOccurrences(of: "\n", with: " "))
                    .font(.system(size: 12, design: .serif).italic())
                    .foregroundStyle(tokens.ink2)
                    .lineLimit(1)
                if !showsToday {
                    HStack(spacing: 6) {
                        primaryButton(iconOnly: false)
                        secondaryButton
                    }
                    .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var large: some View {
        VStack(spacing: 10) {
            FaceView(face: entry.face, snapshot: snapshot, style: .full, motion: false, liveTime: showsToday ? nil : liveTime)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !showsToday {
                HStack(spacing: 6) {
                    primaryButton(iconOnly: false)
                    secondaryButton
                }
            }
        }
    }

    /// Ticks every second by itself while running, so entries only need to change once a minute.
    private var liveTime: Text? {
        guard entry.state.isRunning, let end = entry.state.stageEnd else { return nil }
        switch snapshot.phase {
        case .focus, .rest:
            return end > entry.date ? Text(timerInterval: entry.date...end, countsDown: true) : nil
        case .flow:
            return Text("+\(Text(end, style: .timer))")
        case .idle:
            return nil
        }
    }

    private var time: Text {
        if showsToday { return Text(ClockText.duration(snapshot.todayFocused)) }
        return liveTime ?? Text(snapshot.timeText)
    }

    @ViewBuilder
    private func primaryButton(iconOnly: Bool) -> some View {
        let style = OlivineButtonStyle(.primary, phase: snapshot.phase, paused: snapshot.isPaused)
        switch snapshot.phase {
        case .idle:
            Button(intent: StartFocusIntent()) { label("Start", "play.fill", iconOnly) }.buttonStyle(style)
        case .focus:
            Button(intent: TogglePauseIntent()) {
                label(snapshot.isPaused ? "Resume" : "Pause", snapshot.isPaused ? "play.fill" : "pause.fill", iconOnly)
            }
            .buttonStyle(style)
        case .flow:
            Button(intent: TakeBreakIntent()) { label("Break", "cup.and.saucer.fill", iconOnly) }.buttonStyle(style)
        case .rest:
            Button(intent: StartFocusIntent()) { label("Resume", "play.fill", iconOnly) }.buttonStyle(style)
        }
    }

    @ViewBuilder
    private var secondaryButton: some View {
        let style = OlivineButtonStyle(.secondary, phase: snapshot.phase)
        switch snapshot.phase {
        case .focus:
            Button(intent: ExtendIntent()) { Text("+5m") }.buttonStyle(style)
        case .rest:
            Button(intent: ExtendIntent()) { Text("+1m") }.buttonStyle(style)
        case .flow:
            Button(intent: EndSessionIntent()) { label("End", "stop.fill", true) }.buttonStyle(style)
        case .idle:
            EmptyView()
        }
    }

    @ViewBuilder
    private func label(_ title: String, _ symbol: String, _ iconOnly: Bool) -> some View {
        if iconOnly {
            Label(title, systemImage: symbol).labelStyle(.iconOnly)
        } else {
            Label(title, systemImage: symbol)
        }
    }
}
