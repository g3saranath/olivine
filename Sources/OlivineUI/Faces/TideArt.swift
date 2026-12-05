import OlivineCore
import SwiftUI

/// A Liquid Glass vial that fills with brass as you focus, brims over in flow,
/// then drains olive as you spend your earned rest.
enum TideArt {
    static func draw(_ ctx: GraphicsContext, _ r: FaceRender) {
        let tk = r.tokens
        let phase = r.phase
        let vw: CGFloat = r.bare ? 108 : 86
        let vx: CGFloat = r.bare ? 150 - vw / 2 : 56
        let vy: CGFloat = r.bare ? 32 : 44
        let vh: CGFloat = r.bare ? 236 : 214
        let ix = vx + 6
        let iw = vw - 12
        let iy = vy + 6
        let ih = vh - 12
        let bottom = iy + ih - 3
        let top = iy + 24
        let level: CGFloat = switch phase {
        case .idle: 0
        case .focus: r.progress
        case .flow: 1
        case .rest: 1 - r.progress
        }
        let surfaceY = phase == .flow ? iy + 10 : bottom - level * (bottom - top)
        let wave = CGFloat(r.time * 0.9)

        var surfacePoints: [CGPoint] = []
        var x = ix - 2
        while x <= ix + iw + 2 {
            surfacePoints.append(CGPoint(x: x, y: surfaceY + 2.3 * sin((x - ix) / iw * .pi * 2.3 + 0.8 + wave)))
            x += 2
        }
        let surface = polyline(surfacePoints)
        var liquid = surface
        liquid.addLine(to: CGPoint(x: ix + iw + 2, y: iy + ih + 4))
        liquid.addLine(to: CGPoint(x: ix - 2, y: iy + ih + 4))
        liquid.closeSubpath()
        let metal = GraphicsContext.Shading.linearGradient(
            FaceMaterial.metal(phase),
            startPoint: CGPoint(x: ix, y: 0),
            endPoint: CGPoint(x: ix + iw, y: 0)
        )

        ctx.blurred(5) { layer in
            layer.fill(
                Path(ellipseIn: CGRect(x: vx + vw / 2 - vw * 0.55, y: vy + vh + 3, width: vw * 1.1, height: 14)),
                with: .color(.black.opacity(0.32))
            )
        }

        if !r.bare {
            drawGraduations(ctx, r, x: vx, bottom: bottom, top: top)
        }

        let body = Path(roundedRect: CGRect(x: vx, y: vy, width: vw, height: vh), cornerRadius: vw / 2)
        ctx.fill(body, with: .color(tk.glassBody))
        ctx.stroke(body, with: .color(tk.hair2), lineWidth: 1.2)

        let inner = Path(roundedRect: CGRect(x: ix, y: iy, width: iw, height: ih), cornerRadius: iw / 2)
        if level > 0 {
            var fluid = ctx
            fluid.clip(to: inner)
            fluid.fill(liquid, with: metal)
            fluid.fill(liquid, with: .linearGradient(
                Gradient(colors: [.black.opacity(0), .black.opacity(0.28)]),
                startPoint: CGPoint(x: 0, y: surfaceY),
                endPoint: CGPoint(x: 0, y: iy + ih)
            ))
            var rng = SeededRandom(seed: 5)
            let span = bottom - surfaceY - 14
            for _ in 0..<9 {
                let bx = ix + 8 + rng.next() * (iw - 16)
                let base = rng.next()
                let size = 0.8 + rng.next() * 2.2
                guard span > 6 else { continue }
                var offset = (base * span - CGFloat(r.time) * 9).truncatingRemainder(dividingBy: span)
                if offset < 0 { offset += span }
                fluid.stroke(circle(bx, surfaceY + 8 + offset, size), with: .color(.white.opacity(0.38)), lineWidth: 0.8)
            }
            fluid.stroke(surface, with: .color(Color(hex: 0xFFF6D8).opacity(0.85)), lineWidth: 1.4)
        }

        if phase == .flow {
            let cx = ix + iw / 2
            var dome = Path()
            dome.move(to: CGPoint(x: ix + 1, y: iy + 10))
            dome.addQuadCurve(to: CGPoint(x: ix + iw - 1, y: iy + 10), control: CGPoint(x: cx, y: iy - 20))
            dome.closeSubpath()
            ctx.fill(dome, with: metal)
            var shine = Path()
            shine.move(to: CGPoint(x: ix + 6, y: iy + 4))
            shine.addQuadCurve(to: CGPoint(x: ix + iw - 6, y: iy + 4), control: CGPoint(x: cx, y: iy - 14))
            ctx.stroke(shine, with: .color(Color(hex: 0xFFF6D8).opacity(0.9)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            let drip = Color(hex: 0xE9C77B)
            var right = Path()
            right.move(to: CGPoint(x: vx + vw - 12, y: vy + 2))
            right.addCurve(to: CGPoint(x: vx + vw + 1, y: vy + 34), control1: CGPoint(x: vx + vw + 2, y: vy + 4), control2: CGPoint(x: vx + vw + 1, y: vy + 18))
            right.addLine(to: CGPoint(x: vx + vw + 1, y: vy + 62))
            ctx.stroke(right, with: .color(drip), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            ctx.fill(circle(vx + vw + 1, vy + 66, 3.6), with: .color(drip))
            var left = Path()
            left.move(to: CGPoint(x: vx + 12, y: vy + 2))
            left.addCurve(to: CGPoint(x: vx - 1, y: vy + 28), control1: CGPoint(x: vx - 2, y: vy + 4), control2: CGPoint(x: vx - 1, y: vy + 16))
            left.addLine(to: CGPoint(x: vx - 1, y: vy + 36))
            ctx.stroke(left, with: .color(drip), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            ctx.fill(circle(vx - 1, vy + 40, 3), with: .color(drip))
        }

        ctx.stroke(inner, with: .color(tk.hair), lineWidth: 1)
        ctx.fill(
            Path(roundedRect: CGRect(x: vx + 10, y: vy + 24, width: 6, height: vh - 76), cornerRadius: 3),
            with: .linearGradient(
                Gradient(colors: [.white.opacity(0.55), .white.opacity(0)]),
                startPoint: CGPoint(x: 0, y: vy + 24),
                endPoint: CGPoint(x: 0, y: vy + vh - 52)
            )
        )
        ctx.fill(Path(ellipseIn: CGRect(x: vx + vw - 20.2, y: vy + 23, width: 6.4, height: 22)), with: .color(.white.opacity(0.28)))
    }

    private static func drawGraduations(_ ctx: GraphicsContext, _ r: FaceRender, x vx: CGFloat, bottom: CGFloat, top: CGFloat) {
        let tk = r.tokens
        let isRest = r.phase == .rest
        let minutes = Int(((isRest ? r.snapshot.stageTarget : r.snapshot.plannedFocus) / 60).rounded())
        let step = isRest ? 0.5 : Double(max(1, minutes / 25))
        let count = Int(Double(minutes) / step)
        guard count > 0 else { return }
        for i in 0...count {
            let value = Double(i) * step
            let y = bottom - CGFloat(value / Double(minutes)) * (bottom - top)
            let isMajor = isRest ? value.truncatingRemainder(dividingBy: 1) == 0 : Int(value) % 5 == 0
            ctx.stroke(
                polyline([CGPoint(x: vx - 7, y: y), CGPoint(x: vx - (isMajor ? 17 : 12), y: y)]),
                with: .color(tk.ink2.opacity(isMajor ? 0.9 : 0.45)),
                lineWidth: isMajor ? 1.2 : 0.8
            )
            if isMajor {
                ctx.draw(
                    Text("\(Int(value))").font(.system(size: 9, weight: .medium, design: .monospaced)).foregroundStyle(tk.ink2),
                    at: CGPoint(x: vx - 21, y: y),
                    anchor: .trailing
                )
            }
        }
    }
}
