import AppKit
import OlivineCore
import OlivineUI
import SwiftUI

@main
enum Entry {
    @MainActor
    static func main() {
        // Developer aid: `Olivine --render-faces <dir>` writes contact sheets of every face and exits.
        if let flag = CommandLine.arguments.firstIndex(of: "--render-faces") {
            let path = CommandLine.arguments.dropFirst(flag + 1).first ?? "face-renders"
            FaceRenderTool.run(into: URL(fileURLWithPath: path))
            return
        }
        LegacyMigration.run()
        OlivineApp.main()
    }
}

struct OlivineApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            ControlDeck()
                .environment(appDelegate.session)
        } label: {
            MenuBarLabel(session: appDelegate.session)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(appDelegate.session)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let session = SessionController()
    private var island: IslandController?
    private var pill: PillController?
    private lazy var deck = DeckPanelController(session: session)
    private var shortcutsOn: Bool?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        session.notifier.configure()
        island = IslandController(session: session) { [weak self] in self?.deck.toggle() }
        pill = PillController(session: session)
        observeChanges { [weak self] in self?.updateShortcuts() }
        if openedByPerson {
            deck.show()
        }
    }

    /// Opening Olivine again while it runs (Finder, Spotlight, `open`) brings up the controls.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        deck.show()
        return false
    }

    /// True when someone opened the app directly, rather than at login or through a `olivine://` link.
    private var openedByPerson: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == AEEventID(kAEOpenApplication) else { return false }
        let launchedAtLogin = event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        return !launchedAtLogin
    }

    private func updateShortcuts() {
        let enabled = session.preferences.globalShortcuts
        guard enabled != shortcutsOn else { return }
        shortcutsOn = enabled
        guard enabled else {
            GlobalShortcuts.shared.disable()
            return
        }
        GlobalShortcuts.shared.enable([
            1: { [weak self] in self?.startOrToggle() },
            2: { [weak self] in self?.deck.toggle() },
            3: { [weak self] in self?.session.takeBreak() },
        ])
    }

    private func startOrToggle() {
        let phase = session.snapshot.phase
        if phase == .idle || phase == .rest { session.startFocus() } else { session.togglePause() }
    }

    /// `olivine://start/40m`, `toggle`, `pause`, `resume`, `extend`, `remaining/10m`, `length/52m`,
    /// `break/10m`, `end`, `undo`, `face/<name>`, `open`, `settings`. For Shortcuts, Raycast, Alfred and scripts.
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "olivine" {
            let argument = url.pathComponents.dropFirst().first?.removingPercentEncoding
            handle(command: url.host() ?? "", argument: argument)
        }
    }

    private func handle(command: String, argument: String?) {
        let snapshot = session.snapshot
        let length = argument.flatMap(DurationInput.parse)
        switch command {
        case "start": session.startFocus(length: length)
        case "toggle": startOrToggle()
        case "pause": if !snapshot.isPaused, snapshot.phase != .idle { session.togglePause() }
        case "resume": if snapshot.isPaused { session.togglePause() }
        case "extend": if let length { session.adjust(by: length) } else { session.extend() }
        case "remaining": if let length { session.setRemaining(length) }
        case "length": if let length { session.preferences.focusLength = min(max(length, Preferences.focusRange.lowerBound), Preferences.focusRange.upperBound) }
        case "break": session.takeBreak(length: length)
        case "end": session.endSession()
        case "undo": session.undo()
        case "face": if let face = argument.flatMap(Face.init(rawValue:)) { session.setFace(face) }
        case "settings": SettingsOpener.open()
        case "open": deck.show()
        default: break
        }
    }
}
