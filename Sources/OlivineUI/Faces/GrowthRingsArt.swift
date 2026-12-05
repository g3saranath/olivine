import OlivineCore
import SwiftUI

/// The day as a cross-section: each session lays down a brass ring, breaks leave thin olive lines,
/// and the newest ring is still being drawn.
enum GrowthRingsArt {
    static func draw(_ ctx: GraphicsContext, _ r: FaceRender) {
        let tk = r.tokens
        let cx: CGFloat = 150
        let cy: CGFloat = r.bare ? 150 : 128
        let maxRadius: CGFloat = r.bare ? 138 : 100
        let pith: CGFloat = r.bare ? 9 : 7
        let bands = r.snapshot.bands
        let total = bands.reduce(0) { $0 + $1.minutes }
        let scale = total > 0 ? (maxRadius - pith) / CGFloat(total) : 0

        func wobble(_ radius: CGFloat, _ angle: CGFloat) -> CGFloat {
            radius * (1 + 0.02 * sin(3 * angle + 0.7) + 0.011 * sin(5 * angle + 2.1) + 0.005 * sin(11 * angle + 0.4))
        }
        func loop(_ radius: CGFloat, to fraction: CGFloat = 1) -> [CGPoint] {
            let start = -CGFloat.pi / 2
            let steps = max(10, Int(200 * fraction))
            return (0...steps).map { i in
                let angle = start + CGFloat(i) / CGFloat(steps) * fraction * 2 * .pi
                return polar(cx, cy, wobble(radius, angle), angle)
            }
        }

        if total > 0 {
            ctx.blurred(7) { layer in
                layer.fill(circle(cx + 4, cy + 8, pith + CGFloat(total) * scale), with: .color(.black.opacity(0.28)))
            }
        } else {
            ctx.stroke(circle(cx, cy, maxRadius * 0.6), with: .color(tk.ink2.opacity(0.4)), style: StrokeStyle(lineWidth: 0.9, dash: [2, 3]))
        }

        var inner = pith
        var alternate = 0
        var stylus: (point: CGPoint, kind: RingBand.Kind)?
        for band in bands {
            let outer = inner + CGFloat(band.minutes) * scale
            let fraction = CGFloat(min(1, max(0, band.fraction)))
            let colors: [UInt32] = switch band.kind {
            case .focus: [0xC9A052, 0xB98E40]
            case .drift: [0xEDCB7A, 0xEDCB7A]
            case .rest: [0x7C8F58, 0x8FA368]
            }
            let fill = Color(hex: colors[alternate % 2])
            alternate += 1
            let outerPoints = loop(outer, to: fraction)
            let innerPoints = loop(inner, to: fraction)
            if fraction >= 1 {
                var ring = polyline(outerPoints, closed: true)
                ring.addPath(polyline(innerPoints.reversed(), closed: true))
                ctx.fill(ring, with: .color(fill), style: FillStyle(eoFill: true))
            } else {
                ctx.stroke(polyline(loop(outer), closed: true), with: .color(tk.ink2.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, dash: [2, 3]))
                ctx.fill(polyline(outerPoints + innerPoints.reversed(), closed: true), with: .color(fill))
            }
            if band.kind == .focus && outer - inner > 4 {
                for t in [0.36, 0.7] as [CGFloat] {
                    ctx.stroke(
                        polyline(loop(inner + (outer - inner) * t, to: fraction), closed: fraction >= 1),
                        with: .color(Color(hex: 0x7A5A22).opacity(0.32)),
                        lineWidth: 0.6
                    )
                }
            }
            let lateWood: UInt32 = switch band.kind {
            case .focus: 0x3E2E10
            case .drift: 0x6E5020
            case .rest: 0x2A3220
            }
            ctx.stroke(polyline(outerPoints, closed: fraction >= 1), with: .color(Color(hex: lateWood).opacity(0.5)), lineWidth: 0.9)
            if band.forming, let head = loop((inner + outer) / 2, to: max(0.001, fraction)).last {
                stylus = (head, band.kind)
            }
            inner = outer
        }

        if total > 0 {
            for (index, angle) in [1.15, 3.9, 5.2].enumerated() {
                let end = maxRadius * [0.55, 0.42, 0.3][index]
                ctx.stroke(
                    polyline([polar(cx, cy, pith + 2, angle), polar(cx, cy, end, angle + 0.04)]),
                    with: .color(Color(hex: 0x2A1E08).opacity(0.35)),
                    style: StrokeStyle(lineWidth: 0.9, lineCap: .round)
                )
            }
        }
        ctx.fill(circle(cx, cy, pith), with: .color(Color(hex: 0x4A3612)))
        ctx.fill(circle(cx - 1.5, cy - 1.5, pith * 0.35), with: .color(Color(hex: 0xE2BC66).opacity(0.5)))

        if let stylus {
            let glow: SessionSnapshot.Phase = switch stylus.kind {
            case .focus: .focus
            case .drift: .flow
            case .rest: .rest
            }
            ctx.blurred(4) { layer in
                layer.fill(circle(stylus.point.x, stylus.point.y, r.bare ? 13 : 10), with: .color(FaceMaterial.glow(glow).opacity(0.55)))
            }
            ctx.fill(circle(stylus.point.x, stylus.point.y, r.bare ? 5 : 3.8), with: .color(Color(hex: 0xFFF8E1)))
        }
    }
}
