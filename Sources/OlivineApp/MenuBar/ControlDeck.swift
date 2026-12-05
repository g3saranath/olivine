import AppKit
import OlivineCore
import OlivineUI
import SwiftUI

/// The Olivine panel: the chosen face (a dial you can scroll or click), the setup or actions for this
/// moment, today's ledger and a face switcher.
struct ControlDeck: View {
    @Environment(SessionController.self) private var session
    @Environment(\.olivine) private var tokens
    @State private var editingTime = false

    var body: some View {
        let snapshot = session.snapshot
        let idle = snapshot.phase == .idle
        VStack(alignment: .leading, spacing: 0) {
            header(snapshot)
            FaceDial(session: session, editing: $editingTime)
                .frame(width: 250, height: 250)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)

            if editingTime && !idle {
                TimeEditor(session: session) { editingTime = false }
                    .padding(.bottom, 12)
            }
            if let notice = session.awayNotice {
                Banner(symbol: "moon.zzz", text: "You were away \(LengthWords.minutes(notice.duration)). The clock paused while you were gone.") {
                    AwayActions(session: session, compact: true)
                }
                .padding(.bottom, 12)
            }
            if let undo = session.undoEntry {
                Banner(symbol: "arrow.uturn.backward", text: "\(undo.label).") {
                    Button("Undo") { session.undo() }
                        .buttonStyle(OlivineButtonStyle(.secondary))
                        .keyboardShortcut("z")
                }
                .padding(.bottom, 12)
            }

            if idle {
                SessionSetup(session: session)
                    .padding(.bottom, 12)
            } else if session.awayNotice == nil {
                meta(snapshot)
                    .padding(.bottom, 12)
            }
            if session.awayNotice == nil {
                SessionActions(session: session, snapshot: snapshot, large: true, spaceShortcut: !idle && !editingTime)
            }
            divider
            today(snapshot)
            divider
            FaceSwitcher(selection: session.preferences.face) { session.setFace($0) }
            divider
            footer
        }
        .padding(16)
        .frame(width: 340)
        .onChange(of: snapshot.phase) { _, _ in editingTime = false }
    }

    private var divider: some View {
        Rectangle().fill(tokens.hair2).frame(height: 1).padding(.vertical, 12)
    }

    private func header(_ snapshot: SessionSnapshot) -> some View {
        HStack {
            Eyebrow(snapshot.phase, paused: snapshot.isPaused, text: snapshot.label)
            Spacer()
            Picker("When time is up", selection: Binding(get: { session.preferences.driftMode }, set: { session.setDriftMode($0) })) {
                ForEach(DriftMode.allCases) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .help("Flow keeps going past the planned end and banks rest. Strict starts the break on time.")
        }
    }

    private func meta(_ snapshot: SessionSnapshot) -> some View {
        HStack {
            switch snapshot.phase {
            case .focus, .flow:
                HStack(spacing: 5) {
                    StateGlyph(.rest, size: 9)
                    Text("\(LengthWords.short(snapshot.bankedRest)) rest banked")
                }
                .foregroundStyle(tokens.olive)
            case .rest:
                Text(snapshot.restFinished ? "Break finished" : "Back at \(clock(snapshot.stageEnd))")
                    .foregroundStyle(tokens.ink2)
            case .idle:
                EmptyView()
            }
            Spacer()
            Group {
                if snapshot.isPaused {
                    Text("Paused")
                } else if snapshot.phase == .focus, let end = snapshot.stageEnd {
                    Text("Ends at \(clock(end))")
                } else {
                    Text("Session \(max(1, snapshot.sessionsToday)) today")
                }
            }
            .foregroundStyle(tokens.ink2)
        }
        .font(.system(size: 12, weight: .medium))
    }

    private func today(_ snapshot: SessionSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("TODAY").font(.system(size: 10.5, weight: .bold)).tracking(1.1).foregroundStyle(tokens.ink2)
                Spacer()
                Text("\(ClockText.duration(snapshot.todayFocused)) focused")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(tokens.ink2)
            }
            if snapshot.bands.isEmpty {
                Text("Your first session will appear here.")
                    .font(.system(size: 12, design: .serif).italic())
                    .foregroundStyle(tokens.ink2)
            } else {
                LedgerStrip(bands: snapshot.bands)
            }
        }
    }

    private var footer: some View {
        HStack {
            Button("Settings…") { SettingsOpener.open() }
                .keyboardShortcut(",")
            Spacer()
            Button("Quit Olivine") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .buttonStyle(.plain)
        .font(.system(size: 13))
        .foregroundStyle(tokens.ink1)
    }

    private func clock(_ date: Date?) -> String {
        date?.formatted(date: .omitted, time: .shortened) ?? "soon"
    }
}

/// The face as a dial: scroll to change the length (or the time left), click to type it.
private struct FaceDial: View {
    let session: SessionController
    @Binding var editing: Bool
    @State private var dial = ScrollDial()
    @State private var hovering = false
    @Environment(\.olivine) private var tokens

    var body: some View {
        let snapshot = session.snapshot
        let idle = snapshot.phase == .idle
        FaceView(face: session.preferences.face, snapshot: snapshot, motion: session.preferences.ambientMotion == .subtle)
            .contentShape(Rectangle())
            .onHover { inside in
                hovering = inside
                if inside { dial.start { direction, coarse in step(direction, coarse: coarse) } } else { dial.stop() }
            }
            .onTapGesture {
                if !idle { editing.toggle() }
            }
            .overlay(alignment: .top) {
                if hovering && !editing {
                    Text(idle ? "Scroll to change the length" : "Scroll to add or remove minutes · click to type")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(tokens.ink2)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(tokens.surface.opacity(0.92)))
                        .allowsHitTesting(false)
                }
            }
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: step(1, coarse: false)
                case .decrement: step(-1, coarse: false)
                @unknown default: break
                }
            }
            .onDisappear { dial.stop() }
    }

    /// One minute per step, five with ⌥.
    private func step(_ direction: Int, coarse: Bool) {
        let delta = TimeInterval(direction) * (coarse ? 300 : 60)
        if session.snapshot.phase == .idle {
            let rounded = (session.preferences.focusLength / 60).rounded() * 60
            session.preferences.focusLength = min(max(rounded + delta, Preferences.focusRange.lowerBound), Preferences.focusRange.upperBound)
        } else {
            session.adjust(by: delta)
        }
    }
}

/// Type exactly how much is left.
private struct TimeEditor: View {
    let session: SessionController
    let onDone: () -> Void
    @State private var value: TimeInterval
    @Environment(\.olivine) private var tokens

    init(session: SessionController, onDone: @escaping () -> Void) {
        self.session = session
        self.onDone = onDone
        _value = State(initialValue: max(60, (max(0, session.snapshot.remaining) / 60).rounded() * 60))
    }

    var body: some View {
        let phase = session.snapshot.phase
        let label = phase == .rest ? "Break left" : "Time left"
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(tokens.ink2)
                LengthField(
                    length: $value,
                    range: phase == .rest ? Preferences.breakRange : Preferences.focusRange,
                    title: label,
                    autofocus: true,
                    onSubmit: apply
                )
                Spacer(minLength: 4)
                Button("Cancel", action: onDone)
                    .buttonStyle(OlivineButtonStyle(.secondary))
                    .keyboardShortcut(.cancelAction)
                Button("Set", action: apply)
                    .buttonStyle(OlivineButtonStyle(.primary, phase: phase))
            }
            Text("Type 37, 1h 15m or 45:30. ↑ and ↓ change it by a minute.")
                .font(.system(size: 11))
                .foregroundStyle(tokens.ink2)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(tokens.control))
    }

    private func apply() {
        session.setRemaining(value)
        onDone()
    }
}

/// Before a block: what you're working on, how long, and what kind of break.
private struct SessionSetup: View {
    @Bindable var session: SessionController
    @Environment(\.olivine) private var tokens

    var body: some View {
        let typed = IntentText.split(session.preferences.intention).length
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                TextField("Intention", text: $session.preferences.intention, prompt: Text("What are you working on? Try “Write report 40m”"))
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { session.startFocus() }
                if let typed {
                    Text("Return starts a \(LengthWords.block(typed)) block")
                        .font(.system(size: 11))
                        .foregroundStyle(tokens.ink2)
                }
            }
            HStack(spacing: 6) {
                ForEach(IntentTag.allCases) { tag in
                    let selected = session.preferences.intent == tag
                    Button(tag.displayName) { session.preferences.intent = tag }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(selected ? tokens.ink1 : tokens.ink2)
                        .padding(.horizontal, 10)
                        .frame(height: 24)
                        .background(RoundedRectangle(cornerRadius: 8).fill(selected ? tokens.canvas : tokens.control))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(selected ? tokens.brass : tokens.hair, lineWidth: selected ? 1 : 0.5))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            PresetChips(session: session)
            HStack(spacing: 8) {
                fieldLabel("Length")
                LengthField(length: $session.preferences.focusLength)
                Spacer(minLength: 4)
                fieldLabel("Break")
                BreakPicker(preferences: $session.preferences)
            }
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text).font(.system(size: 12, weight: .medium)).foregroundStyle(tokens.ink2)
    }
}

/// One click to Classic, Deep work or Sprint (editable in Settings).
private struct PresetChips: View {
    @Bindable var session: SessionController
    @Environment(\.olivine) private var tokens

    var body: some View {
        let active = session.preferences.activePreset?.id
        HStack(spacing: 6) {
            ForEach(session.preferences.presets.prefix(3)) { preset in
                let selected = preset.id == active
                let detail = "\(LengthWords.short(preset.focus)) · \(preset.rest.map(LengthWords.short) ?? "earned")"
                Button { session.preferences.apply(preset) } label: {
                    VStack(spacing: 1) {
                        Text(preset.name)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(selected ? tokens.ink1 : tokens.ink2)
                        Text(detail)
                            .font(.system(size: 11.5, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(selected ? tokens.brass : tokens.ink1)
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(selected ? tokens.canvas : tokens.control))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(selected ? tokens.brass : tokens.hair, lineWidth: selected ? 1 : 0.5)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(preset.name) preset, \(detail)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

/// Earned breaks or a fixed length, chosen from a menu.
struct BreakPicker: View {
    @Binding var preferences: Preferences

    private enum Choice: Hashable {
        case earned
        case fixed(TimeInterval)
    }

    var body: some View {
        let lengths = Set([3, 5, 10, 15].map { TimeInterval($0 * 60) } + [preferences.fixedBreak]).sorted()
        Menu {
            Picker("Break", selection: choice) {
                Text("Earned · 1 min per \(preferences.earnedRatio) min").tag(Choice.earned)
                ForEach(lengths, id: \.self) { length in
                    Text("\(LengthWords.short(length)) break").tag(Choice.fixed(length))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Divider()
            Button("Break settings…") { SettingsOpener.open() }
        } label: {
            Text(preferences.breakMode == .earned ? "Earned" : "\(LengthWords.short(preferences.fixedBreak))")
                .font(.system(size: 12, weight: .semibold))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Break length")
    }

    private var choice: Binding<Choice> {
        Binding {
            preferences.breakMode == .earned ? .earned : .fixed(preferences.fixedBreak)
        } set: { newValue in
            switch newValue {
            case .earned:
                preferences.breakMode = .earned
            case .fixed(let length):
                preferences.breakMode = .fixed
                preferences.fixedBreak = length
            }
        }
    }
}

/// A short message with its actions, such as Undo.
private struct Banner<Actions: View>: View {
    let symbol: String
    let text: String
    @ViewBuilder let actions: Actions
    @Environment(\.olivine) private var tokens

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tokens.ink2)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(tokens.ink1)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 6)
            actions
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(tokens.control))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(tokens.hair, lineWidth: 0.5))
    }
}

/// One-click face switching at the bottom of the panel.
struct FaceSwitcher: View {
    let selection: Face
    let onSelect: (Face) -> Void
    @Environment(\.olivine) private var tokens

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("FACE").font(.system(size: 10.5, weight: .bold)).tracking(1.1).foregroundStyle(tokens.ink2)
            HStack(spacing: 0) {
                ForEach(Face.allCases) { face in
                    let selected = face == selection
                    Button { onSelect(face) } label: {
                        VStack(spacing: 5) {
                            FaceView(face: face, snapshot: .sample(.focus), style: .bare, motion: false)
                                .padding(6)
                                .frame(width: 50, height: 50)
                                .background(FacePlate(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(selected ? tokens.brass : .clear, lineWidth: 2))
                            Text(face.displayName)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(selected ? tokens.ink1 : tokens.ink2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(face.displayName) face")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }
}
