import AppKit
import OlivineCore
import OlivineUI
import SwiftUI

/// Renders every face in every state to PNG contact sheets, for design review without clicking through the app.
@MainActor
enum FaceRenderTool {
    static func run(into directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for scheme in [ColorScheme.dark, .light] {
            let name = scheme == .dark ? "faces-dark.png" : "faces-light.png"
            let sheet = ContactSheet().environment(\.colorScheme, scheme)
            write(sheet, to: directory.appendingPathComponent(name))
        }
        let sessions = SessionSnapshot.Phase.allCases.filter { $0 != .idle }.map(previewSession)
        let idle = previewSession(.idle)
        write(IslandSheet(sessions: [idle] + sessions), to: directory.appendingPathComponent("island.png"))
        for scheme in [ColorScheme.dark, .light] {
            let deck = HStack(alignment: .top, spacing: 24) {
                ForEach(Array(([idle] + sessions).enumerated()), id: \.offset) { _, session in
                    ControlDeck()
                        .environment(session)
                        .background(OlivineTokens.resolve(scheme).surface)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
            .padding(28)
            .background(OlivineTokens.resolve(scheme).canvas)
            capture(deck, scheme: scheme, to: directory.appendingPathComponent(scheme == .dark ? "panel-dark.png" : "panel-light.png"))
        }
        for phase in SessionSnapshot.Phase.allCases {
            UserDefaults.standard.removePersistentDomain(forName: previewSuite(phase))
        }
        print("Wrote face contact sheets to \(directory.path)")
    }

    private static func previewSuite(_ phase: SessionSnapshot.Phase) -> String {
        "app.olivine.preview.\(phase.rawValue)"
    }

    /// A controller over a throwaway store, holding the same sample moment the mockups show.
    private static func previewSession(_ phase: SessionSnapshot.Phase) -> SessionController {
        let store = SharedStore(defaults: UserDefaults(suiteName: previewSuite(phase)))
        let now = Date()
        var state = TimerState()
        var ledger = DayLedger(day: now)
        let started = now.addingTimeInterval(phase == .focus ? -17.7 * 60 : -28.2 * 60 - (phase == .rest ? 45 : 0))
        if phase != .idle {
            state.startFocus(intent: .code, intention: "Finish the timeline provider", length: 25 * 60, mode: .flow, at: started)
        }
        if phase == .rest, let record = state.startRest(at: now.addingTimeInterval(-45), length: 5 * 60) {
            ledger.record(record)
        }
        store.state = state
        store.ledger = ledger
        return SessionController(store: store, watchesSystem: false)
    }

    /// Draws the view the way it appears on screen: hosted in a real (offscreen) window, so AppKit
    /// controls such as text fields and pop-up buttons render too, unlike with `ImageRenderer`.
    private static func capture(_ view: some View, scheme: ColorScheme, to url: URL) {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: view.environment(\.colorScheme, scheme))
        let appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        host.appearance = appearance
        let size = host.fittingSize
        let window = NSWindow(
            contentRect: NSRect(origin: CGPoint(x: -20_000, y: -20_000), size: size),
            styleMask: .borderless, backing: .buffered, defer: false
        )
        window.appearance = appearance
        window.contentView = host
        window.orderFrontRegardless()
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        host.display()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        window.orderOut(nil)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    private static func write(_ view: some View, to url: URL) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let image = renderer.cgImage,
              let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else {
            print("Couldn’t render \(url.lastPathComponent)")
            return
        }
        try? data.write(to: url)
    }
}

private struct IslandSheet: View {
    let sessions: [SessionController]
    private let metrics = IslandMetrics(hasNotch: true, notchWidth: 185, notchHeight: 32)

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            ForEach(Array(sessions.enumerated()), id: \.offset) { _, session in
                HStack(alignment: .top, spacing: 40) {
                    notched(IslandView(session: session, metrics: metrics, hover: HoverState(), onToggleDeck: {}))
                    notched(IslandView(session: session, metrics: metrics, hover: HoverState(expanded: true), onToggleDeck: {}))
                }
            }
        }
        .padding(28)
        .background(Color(hex: 0x2A2D27))
    }

    /// Draws the island under a stand-in menu bar with the camera notch in black, as it looks on a
    /// MacBook. Any misalignment shows as black notch poking out from under the island.
    private func notched(_ island: some View) -> some View {
        ZStack(alignment: .top) {
            Rectangle().fill(Color(hex: 0x3A3D36)).frame(width: 520, height: 32)
            UnevenRoundedRectangle(bottomLeadingRadius: 9, bottomTrailingRadius: 9, style: .continuous)
                .fill(.black)
                .frame(width: metrics.notchWidth, height: metrics.notchHeight)
            island
        }
        .frame(width: 520, height: 150, alignment: .top)
    }
}

private struct ContactSheet: View {
    @Environment(\.olivine) private var tokens
    private let phases: [SessionSnapshot.Phase] = [.focus, .flow, .rest, .idle]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(Face.allCases) { face in
                HStack(spacing: 14) {
                    Text(face.displayName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tokens.ink1)
                        .frame(width: 110, alignment: .leading)
                    ForEach(phases, id: \.self) { phase in
                        FaceView(face: face, snapshot: .sample(phase), motion: false)
                            .frame(width: 240, height: 240)
                            .background(FacePlate(cornerRadius: 18))
                    }
                    VStack(spacing: 10) {
                        FaceView(face: face, snapshot: .sample(.focus), style: .bare, motion: false)
                            .padding(8)
                            .frame(width: 72, height: 72)
                            .background(FacePlate(cornerRadius: 14))
                        FaceGlyph(face: face, phase: .focus, progress: 0.7)
                            .frame(width: 32, height: 32)
                            .colorInvert(tokens.isDark)
                    }
                }
            }
        }
        .padding(28)
        .background(tokens.canvas)
    }
}

private extension View {
    @ViewBuilder
    func colorInvert(_ enabled: Bool) -> some View {
        if enabled { colorInvert() } else { self }
    }
}
