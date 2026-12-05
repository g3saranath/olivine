import OlivineCore
import SwiftUI

/// Climb a contour map to the summit at the planned end, walk the ridge in flow,
/// then descend into the olive valley on break.
enum AscentArt {
    private static let summit = CGPoint(x: 204, y: 98)
    private static let climb = catmullRom([
        CGPoint(x: 30, y: 270), CGPoint(x: 66, y: 248), CGPoint(x: 56, y: 216), CGPoint(x: 98, y: 200),
        CGPoint(x: 112, y: 170), CGPoint(x: 146, y: 162), CGPoint(x: 150, y: 132), CGPoint(x: 182, y: 120), summit,
    ])
    private static let ridge = catmullRom([summit, CGPoint(x: 226, y: 88), CGPoint(x: 250, y: 86), CGPoint(x: 280, y: 72)])
    private static let descent = catmullRom([
        summit, CGPoint(x: 228, y: 122), CGPoint(x: 240, y: 160), CGPoint(x: 264, y: 190), CGPoint(x: 272, y: 234),
    ])
    private static let contours: [(path: Path, index: Bool)] = (1...15).map { i in
        let base = 10.5 * CGFloat(i)
        let cx = summit.x - CGFloat(i) * 4
        let cy = summit.y + CGFloat(i) * 3.4
        let points = (0...96).map { j -> CGPoint in
            let a = CGFloat(j) / 96 * 2 * .pi
            let fi = CGFloat(i)
            let radius = base * (1 + 0.17 * sin(2 * a + fi * 0.35) + 0.07 * sin(5 * a + 1.3 + fi * 0.2) + 0.03 * sin(9 * a + fi))
            return CGPoint(x: cx + radius * cos(a), y: cy + radius * sin(a))
        }
        return (polyline(points, closed: true), i % 4 == 0)
    }

    static func draw(_ ctx: GraphicsContext, _ r: FaceRender) {
        let tk = r.tokens
        let phase = r.phase

        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: 300, height: 300)),
            with: .radialGradient(
                Gradient(colors: [.white.opacity(tk.isDark ? 0.07 : 0.35), .white.opacity(0)]),
                center: summit, startRadius: 0, endRadius: 180
            )
        )
        for contour in contours {
            ctx.stroke(contour.path, with: .color(contour.index ? tk.topo2 : tk.topo), lineWidth: contour.index ? 1.3 : 0.8)
        }
        ctx.fill(Path(roundedRect: CGRect(x: 26, y: 266, width: 8, height: 8), cornerRadius: 1.5), with: .color(tk.ink2))

        ctx.stroke(polyline(climb), with: .color(tk.ink2.opacity(0.7)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [3, 4]))
        let climbed = leading(climb, fraction: phase == .idle ? 0 : phase == .focus ? r.progress : 1)
        let line = StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round)
        ctx.blurred(3) { layer in
            layer.stroke(polyline(climbed), with: .color(FaceMaterial.glow(.focus).opacity(0.22)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
        }
        ctx.stroke(polyline(climbed), with: .color(tk.brass.opacity(phase == .rest ? 0.55 : 1)), style: line)
        var head = climbed.last ?? climb[0]

        if phase == .flow {
            ctx.stroke(polyline(ridge), with: .color(tk.ink2.opacity(0.5)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [2, 4]))
            let walked = leading(ridge, fraction: CGFloat(min(1, r.snapshot.driftMinutes / 8)))
            ctx.stroke(polyline(walked), with: .color(tk.flow), style: StrokeStyle(lineWidth: 3.6, lineCap: .round, dash: [0.1, 6.5]))
            head = walked.last ?? summit
        }
        if phase == .rest {
            ctx.stroke(polyline(descent), with: .color(tk.ink2.opacity(0.6)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [3, 4]))
            let descended = leading(descent, fraction: r.progress)
            ctx.stroke(polyline(descended), with: .color(tk.olive), style: line)
            head = descended.last ?? summit
        }

        var peak = Path()
        peak.move(to: CGPoint(x: summit.x, y: summit.y - 10))
        peak.addLine(to: CGPoint(x: summit.x + 8.5, y: summit.y + 4))
        peak.addLine(to: CGPoint(x: summit.x - 8.5, y: summit.y + 4))
        peak.closeSubpath()
        ctx.fill(peak, with: .color(tk.ink1))
        if !r.bare {
            ctx.draw(
                Text(ClockText.countdown(r.snapshot.plannedFocus))
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(tk.ink2),
                at: CGPoint(x: summit.x + 12, y: summit.y - 14),
                anchor: .leading
            )
        }

        let accent = tk.accent(phase)
        ctx.stroke(circle(head.x, head.y, r.bare ? 18 : 13), with: .color(accent.opacity(0.4)), lineWidth: 1.2)
        ctx.fill(circle(head.x, head.y, r.bare ? 9 : 6.5), with: .color(accent))
        ctx.stroke(circle(head.x, head.y, r.bare ? 9 : 6.5), with: .color(tk.canvas), lineWidth: 2)
    }
}
