import OlivineCore
import OlivineUI
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") { GeneralPane() }
            Tab("Faces", systemImage: "circle.lefthalf.filled") { FacesPane() }
            Tab("Sessions", systemImage: "timer") { SessionsPane() }
            Tab("Shortcuts", systemImage: "command") { ShortcutsPane() }
            Tab("Sounds", systemImage: "speaker.wave.2") { SoundsPane() }
        }
    }
}

// MARK: Faces

/// One scrolling form, like System Settings, so every option stays reachable at any window height.
private struct FacesPane: View {
    @Environment(SessionController.self) private var session
    @State private var previewPhase: SessionSnapshot.Phase = .focus

    var body: some View {
        @Bindable var session = session
        Form {
            Section {
                FacePicker(selection: $session.preferences.face)
                    .padding(.vertical, 4)
            } header: {
                Text("Face")
            } footer: {
                Text("Used by the notch island, floating pill and menu bar. Changes apply right away. Each widget can pick its own face in Edit Widget.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section("Preview") {
                HStack(spacing: 24) {
                    FaceView(face: session.preferences.face, snapshot: .sample(previewPhase))
                        .frame(width: 210, height: 210)
                        .padding(10)
                        .background(FacePlate(cornerRadius: 18))
                    VStack(alignment: .leading, spacing: 10) {
                        Text(session.preferences.face.displayName).font(.title3.weight(.semibold))
                        Text(session.preferences.face.kind).font(.system(.body, design: .serif).italic()).foregroundStyle(.secondary)
                        Picker("State", selection: $previewPhase) {
                            Text("Focus").tag(SessionSnapshot.Phase.focus)
                            Text("Flow drift").tag(SessionSnapshot.Phase.flow)
                            Text("Break").tag(SessionSnapshot.Phase.rest)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 6)
            }

            Section("Show the timer in") {
                Toggle(isOn: $session.preferences.showIsland) {
                    Text("Notch island")
                    Text("Grows out of the notch on MacBook displays. When idle, hover the notch to start.")
                }
                Toggle(isOn: $session.preferences.showPill) {
                    Text("Floating pill")
                    Text("Stays above full-screen apps; drag it anywhere")
                }
                Picker(selection: $session.preferences.menuBarStyle) {
                    ForEach(MenuBarStyle.allCases) { Text($0.displayName).tag($0) }
                } label: {
                    Text("Menu bar")
                    Text("Monochrome face icon, like other menu bar items")
                }
            }

            Section("Motion") {
                Picker(selection: $session.preferences.ambientMotion) {
                    ForEach(AmbientMotion.allCases) { Text($0.displayName).tag($0) }
                } label: {
                    Text("Ambient motion")
                    Text("Corona shimmer and rising bubbles in flow and on breaks. Off when Reduce Motion is on.")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 760, height: 620)
    }
}

/// Five face cards that behave as one radio group.
private struct FacePicker: View {
    @Binding var selection: Face
    @Environment(\.olivine) private var tokens

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Face.allCases) { face in
                let selected = face == selection
                Button { selection = face } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            FacePlate(cornerRadius: 12)
                            FaceView(face: face, snapshot: .sample(.focus), style: .bare, motion: false)
                                .padding(12)
                            if selected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(tokens.brassInk)
                                    .frame(width: 20, height: 20)
                                    .background(Circle().fill(tokens.brass))
                                    .padding(7)
                            }
                        }
                        .frame(height: 104)
                        Text(face.displayName).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                        Text(face.kind).font(.system(size: 12, design: .serif).italic()).foregroundStyle(.secondary).lineLimit(1)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(tokens.canvas.opacity(0.6)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(selected ? tokens.brass : tokens.hair2, lineWidth: selected ? 2 : 0.5)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(face.displayName), \(face.kind)")
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
    }
}

// MARK: General

private struct GeneralPane: View {
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(get: { openAtLogin }, set: { setOpenAtLogin($0) })) {
                    Text("Open at login")
                    Text("Olivine lives in the menu bar and starts quietly.")
                }
                if let loginError {
                    Text(loginError).font(.callout).foregroundStyle(.secondary)
                }
            }
            Section {
                LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Development")
            }
        }
        .formStyle(.grouped)
        .frame(width: 760, height: 240)
    }

    private func setOpenAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            openAtLogin = enabled
            loginError = nil
        } catch {
            loginError = "Couldn’t change this: \(error.localizedDescription) Move Olivine to Applications and try again."
        }
    }
}

// MARK: Sessions

private struct SessionsPane: View {
    @Environment(SessionController.self) private var session

    var body: some View {
        @Bindable var session = session
        Form {
            Section("Focus") {
                LabeledContent {
                    LengthField(length: $session.preferences.focusLength)
                } label: {
                    Text("Length")
                    Text("Any length, to the second: 37, 1h 15m or 45:30")
                }
                Picker(selection: Binding(get: { session.preferences.driftMode }, set: { session.setDriftMode($0) })) {
                    Text("Keep going (flow)").tag(DriftMode.flow)
                    Text("Start the break (strict)").tag(DriftMode.strict)
                } label: {
                    Text("When time is up")
                    Text("In flow the clock counts past the planned end and rest keeps banking.")
                }
                Toggle(isOn: $session.preferences.autoStartNext) {
                    Text("Start the next block after a break")
                    Text("Only if you're back when the break ends.")
                }
            }

            Section {
                Picker("Break length", selection: $session.preferences.breakMode) {
                    Text("Earned").tag(BreakMode.earned)
                    Text("Fixed").tag(BreakMode.fixed)
                }
                .pickerStyle(.segmented)
                if session.preferences.breakMode == .earned {
                    Picker("Rest earned", selection: $session.preferences.earnedRatio) {
                        ForEach([3, 4, 5, 6, 10], id: \.self) { Text("1 minute per \($0) minutes focused").tag($0) }
                    }
                } else {
                    LabeledContent("Break") {
                        LengthField(length: $session.preferences.fixedBreak, range: Preferences.breakRange, title: "Break")
                    }
                }
                Stepper(value: $session.preferences.longBreakEvery, in: 0...8) {
                    LabeledContent("Long break", value: session.preferences.longBreakEvery == 0 ? "Off" : "Every \(ordinal(session.preferences.longBreakEvery)) session")
                }
            } header: {
                Text("Breaks")
            } footer: {
                Text("Long breaks are three times as long. You can still pick a different break when one starts.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach($session.preferences.presets) { $preset in
                    let id = preset.id
                    PresetEditorRow(preset: $preset) {
                        session.preferences.presets.removeAll { $0.id == id }
                    }
                }
                Button("Add preset") {
                    let prefs = session.preferences
                    session.preferences.presets.append(FocusPreset(
                        name: "My preset",
                        focus: prefs.focusLength,
                        rest: prefs.breakMode == .fixed ? prefs.fixedBreak : nil
                    ))
                }
            } header: {
                Text("Presets")
            } footer: {
                Text("The first three appear in the Olivine panel for one-click starts.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section("Stepping away") {
                Toggle(isOn: $session.preferences.pauseWhenAway) {
                    Text("Pause when the Mac locks or sleeps")
                    Text("When you're back, choose whether the time away counts.")
                }
                Picker("Short trips count as focus", selection: $session.preferences.awayGrace) {
                    Text("Never").tag(0.0)
                    Text("Up to 1 minute").tag(60.0)
                    Text("Up to 2 minutes").tag(120.0)
                    Text("Up to 5 minutes").tag(300.0)
                }
                .disabled(!session.preferences.pauseWhenAway)
            }
        }
        .formStyle(.grouped)
        .frame(width: 760, height: 640)
    }

    private func ordinal(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: value as NSNumber) ?? "\(value)"
    }
}

private struct PresetEditorRow: View {
    @Binding var preset: FocusPreset
    let onDelete: () -> Void

    var body: some View {
        let lengths = Set([3, 5, 10, 15, 20, 30].map { TimeInterval($0 * 60) } + [preset.rest].compactMap { $0 }).sorted()
        HStack(spacing: 10) {
            TextField("Name", text: $preset.name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 150)
            LengthField(length: $preset.focus, title: "Focus")
            Picker("Break", selection: $preset.rest) {
                Text("Earned break").tag(TimeInterval?.none)
                ForEach(lengths, id: \.self) { Text("\(LengthWords.short($0)) break").tag(TimeInterval?.some($0)) }
            }
            .labelsHidden()
            .frame(width: 140)
            Spacer()
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.borderless)
            .help("Remove this preset")
            .accessibilityLabel("Remove \(preset.name)")
        }
    }
}

// MARK: Shortcuts

private struct ShortcutsPane: View {
    @Environment(SessionController.self) private var session

    var body: some View {
        @Bindable var session = session
        Form {
            Section {
                Toggle(isOn: $session.preferences.globalShortcuts) {
                    Text("Global shortcuts")
                    Text("Work from any app, even full screen.")
                }
            }
            Section("Anywhere") {
                ForEach(GlobalShortcuts.all) { shortcut in
                    LabeledContent(shortcut.title) { key(shortcut.display) }
                }
            }
            .disabled(!session.preferences.globalShortcuts)
            Section("In the Olivine panel") {
                LabeledContent("Pause or resume") { key("Space") }
                LabeledContent("Undo an ending or break") { key("⌘Z") }
                LabeledContent("Change the time over the face") { key("Scroll · ⌥ for 5 min") }
                LabeledContent("Settings") { key("⌘,") }
            }
            Section {
                Text("Automate with links such as olivine://start/40m, olivine://break/10m, olivine://remaining/15m or olivine://toggle.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            } header: {
                Text("Links")
            }
        }
        .formStyle(.grouped)
        .frame(width: 760, height: 520)
    }

    private func key(_ text: String) -> some View {
        Text(text)
            .font(.system(.body, design: .rounded).weight(.semibold))
            .foregroundStyle(.secondary)
    }
}

// MARK: Sounds

private struct SoundsPane: View {
    @Environment(SessionController.self) private var session

    var body: some View {
        @Bindable var session = session
        Form {
            Toggle(isOn: $session.preferences.chimes) {
                Text("Chimes")
                Text("A soft tick at the planned end, and a sound with the end-of-break notification.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 760, height: 160)
    }
}
