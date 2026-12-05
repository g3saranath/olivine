import AppKit
import OlivineCore
import OlivineUI
import SwiftUI

/// The status item: a monochrome template icon (as macOS expects) plus the time.
struct MenuBarLabel: View {
    let session: SessionController
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let snapshot = session.snapshot
        let style = session.preferences.menuBarStyle
        let showTime = style != .iconOnly && snapshot.phase != .idle
        let showIcon = style != .timeOnly || !showTime
        HStack(spacing: 4) {
            if showIcon {
                Image(nsImage: MenuBarIcon.image(face: session.preferences.face, snapshot: snapshot))
            }
            if showTime {
                Text(snapshot.timeText).monospacedDigit()
            }
        }
        .accessibilityLabel("Olivine, \(snapshot.label), \(snapshot.timeText)")
        .onAppear { SettingsOpener.action = openSettings }
    }
}

@MainActor
enum MenuBarIcon {
    private static var cache: [String: NSImage] = [:]
    private static let steps = 24.0

    static func image(face: Face, snapshot: SessionSnapshot) -> NSImage {
        let step = (snapshot.progress * steps).rounded()
        let key = "\(face.rawValue)-\(snapshot.phase.rawValue)-\(Int(step))"
        if let cached = cache[key] { return cached }
        let renderer = ImageRenderer(
            content: FaceGlyph(face: face, phase: snapshot.phase, progress: step / steps)
                .frame(width: 16, height: 16)
        )
        renderer.scale = 2
        let image = renderer.nsImage ?? NSImage(size: NSSize(width: 16, height: 16))
        image.size = NSSize(width: 16, height: 16)
        image.isTemplate = true
        if cache.count > 400 { cache.removeAll() }
        cache[key] = image
        return image
    }
}
