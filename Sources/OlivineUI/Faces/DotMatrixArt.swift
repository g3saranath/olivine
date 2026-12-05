import OlivineCore
import SwiftUI

/// Twenty-five lit rivets over a dot-matrix clock. Flow drift spills into a sixth column.
enum DotMatrixArt {
    static func draw(_ ctx: GraphicsContext, _ r: FaceRender) {
        let phase = r.phase
        let pitch: CGFloat = r.bare ? 46 : 29
        let radius: CGFloat = r.bare ? 16 : 10
        let flow = phase == .flow
        let span = flow ? 5 * pitch + 10 : 4 * pitch
        let x0 = 150 - span / 2
        let y0: CGFloat = r.bare ? 58 : 40
        let lit: CGFloat = switch phase {
        case .idle: 0
        case .flow: 25
        case .focus, .rest: r.progress * 25
        }
        let material: SessionSnapshot.Phase = phase == .rest ? .rest : .focus

        for i in 0..<25 {
            let cx = x0 + CGFloat(i % 5) * pitch
            let cy = y0 + CGFloat(i / 5) * pitch
            dot(ctx, r.tokens, cx, cy, radius, fraction: min(1, max(0, lit - CGFloat(i))), material: material, glow: false)
        }

        if flow {
            let ox = x0 + 5 * pitch + 10
            let divider = ox - pitch / 2 - 5
            ctx.stroke(
                polyline([CGPoint(x: divider, y: y0 - radius), CGPoint(x: divider, y: y0 + 4 * pitch + radius)]),
                with: .color(r.tokens.ink2.opacity(0.5)),
                style: StrokeStyle(lineWidth: 1, dash: [2, 3])
            )
            let drift = CGFloat(r.snapshot.driftMinutes)
            for j in 0..<5 {
                dot(ctx, r.tokens, ox, y0 + CGFloat(j) * pitch, radius, fraction: min(1, max(0, drift - CGFloat(j))), material: .flow, glow: true)
            }
        }

        if !r.bare {
            let time = r.snapshot.timeText.replacingOccurrences(of: "+0", with: "+")
            drawDotText(ctx, r.tokens, time, centerX: 150, top: 184)
        }
    }

    private static func dot(
        _ ctx: GraphicsContext, _ tk: OlivineTokens, _ cx: CGFloat, _ cy: CGFloat, _ radius: CGFloat,
        fraction: CGFloat, material: SessionSnapshot.Phase, glow: Bool
    ) {
        let shape = circle(cx, cy, radius)
        if fraction < 1 {
            ctx.fill(shape, with: .color(tk.dotOff))
            ctx.stroke(shape, with: .color(tk.tickFaint), lineWidth: 0.9)
        }
        guard fraction > 0 else { return }
        if glow || fraction < 1 {
            ctx.blurred(3.2) { layer in
                layer.fill(circle(cx, cy, radius * 1.7), with: .color(FaceMaterial.glow(material).opacity(0.32)))
            }
        }
        let shading = GraphicsContext.Shading.radialGradient(
            FaceMaterial.dome(material),
            center: CGPoint(x: cx - 0.28 * radius, y: cy - 0.4 * radius),
            startRadius: 0,
            endRadius: 1.56 * radius
        )
        if fraction >= 1 {
            ctx.fill(shape, with: shading)
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - radius * 0.63, y: cy - radius * 0.58, width: radius * 0.6, height: radius * 0.36)),
                with: .color(.white.opacity(0.5))
            )
        } else {
            let center = CGPoint(x: cx, y: cy)
            var pie = Path()
            pie.move(to: center)
            pie.addArc(center: center, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * Double(fraction)), clockwise: false)
            pie.closeSubpath()
            ctx.fill(pie, with: shading)
        }
    }

    private static let font: [Character: [String]] = [
        "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
        "3": ["11111", "00010", "00100", "00010", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
        ":": ["0", "0", "1", "0", "1", "0", "0"],
        "+": ["00000", "00100", "00100", "11111", "00100", "00100", "00000"],
    ]

    private static func drawDotText(_ ctx: GraphicsContext, _ tk: OlivineTokens, _ text: String, centerX: CGFloat, top: CGFloat) {
        let glyphs = text.compactMap { font[$0] }
        guard !glyphs.isEmpty else { return }
        let columns = glyphs.reduce(0) { $0 + $1[0].count } + glyphs.count - 1
        let pitch = min(5.8, 250 / CGFloat(columns))
        var x = centerX - CGFloat(columns - 1) * pitch / 2
        var on = Path()
        var off = Path()
        for glyph in glyphs {
            for (row, bits) in glyph.enumerated() {
                for (column, bit) in bits.enumerated() {
                    let px = x + CGFloat(column) * pitch
                    let py = top + CGFloat(row) * pitch
                    if bit == "1" {
                        on.addPath(circle(px, py, pitch * 0.41))
                    } else {
                        off.addPath(circle(px, py, pitch * 0.14))
                    }
                }
            }
            x += CGFloat(glyph[0].count + 1) * pitch
        }
        ctx.fill(off, with: .color(tk.dotOff))
        ctx.fill(on, with: .color(tk.ink1))
    }
}
