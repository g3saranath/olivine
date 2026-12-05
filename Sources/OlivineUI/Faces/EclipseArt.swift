import OlivineCore
import SwiftUI

/// A brass sun slips behind an obsidian moon. Totality at the planned end is flow;
/// on break the moon moves on and the light returns in olive.
enum EclipseArt {
    static func draw(_ ctx: GraphicsContext, _ r: FaceRender) {
        let tk = r.tokens
        let phase = r.phase
        let cx: CGFloat = 150
        let cy: CGFloat = r.bare ? 150 : 120
        let radius: CGFloat = r.bare ? 90 : 68
        let travel = 2.05 * radius
        let moonX: CGFloat = switch phase {
        case .idle: cx - travel
        case .focus: cx - (1 - r.progress) * travel
        case .flow: cx
        case .rest: cx + r.progress * travel
        }
        let glow = FaceMaterial.glow(phase)
        let center = CGPoint(x: cx, y: cy)

        if tk.starOpacity > 0 {
            var rng = SeededRandom(seed: 7)
            for _ in 0..<60 {
                let x = rng.next() * 300
                let y = rng.next() * 300
                let size = 0.45 + rng.next() * 1.05
                let opacity = 0.15 + rng.next() * 0.55
                if hypot(x - cx, y - cy) < radius * 1.55 { continue }
                if !r.bare && y > 215 && abs(x - cx) < 120 { continue }
                ctx.fill(circle(x, y, size), with: .color(tk.ink1.opacity(tk.starOpacity * opacity)))
            }
        }

        if !r.bare {
            ctx.stroke(
                polyline([CGPoint(x: 10, y: cy), CGPoint(x: 290, y: cy)]),
                with: .color(tk.tickFaint),
                style: StrokeStyle(lineWidth: 1, dash: [1.5, 5])
            )
            for x in [cx - travel, cx + travel] {
                ctx.fill(circle(x, cy, 2.2), with: .color(tk.ink2))
            }
            ctx.stroke(circle(moonX, cy, radius), with: .color(tk.ink1.opacity(0.09)), lineWidth: 1)
        }

        if phase == .flow {
            ctx.fill(
                circle(cx, cy, 2 * radius),
                with: .radialGradient(FaceMaterial.halo(glow), center: center, startRadius: 0, endRadius: 2 * radius)
            )
            var rng = SeededRandom(seed: 11)
            let spin = CGFloat(r.time * 0.02)
            let grow = 0.85 + min(r.snapshot.driftMinutes, 8) / 10
            var rays: [(path: Path, width: CGFloat, opacity: Double)] = []
            for i in 0..<110 {
                let angle = CGFloat(i) / 110 * .pi * 2 + rng.next() * 0.04 + spin
                let length = radius * (0.1 + rng.next() * rng.next() * 0.75) * grow
                let ray = polyline([polar(cx, cy, radius * 0.98, angle), polar(cx, cy, radius + length, angle)])
                rays.append((ray, 0.5 + rng.next() * 1.3, 0.2 + Double(rng.next()) * 0.55))
            }
            ctx.blurred(2.6) { layer in
                for ray in rays {
                    layer.stroke(ray.path, with: .color(glow.opacity(ray.opacity)), style: StrokeStyle(lineWidth: ray.width, lineCap: .round))
                }
            }
            var crisp = ctx
            crisp.opacity = 0.75
            for ray in rays {
                crisp.stroke(ray.path, with: .color(glow.opacity(ray.opacity)), style: StrokeStyle(lineWidth: ray.width, lineCap: .round))
            }
        } else {
            let strength: Double = switch phase {
            case .idle, .flow: 1
            case .focus: 1 - Double(r.progress) * 0.6
            case .rest: 0.35 + Double(r.progress)
            }
            var halo = ctx
            halo.opacity = min(1, strength)
            halo.fill(
                circle(cx, cy, 1.75 * radius),
                with: .radialGradient(FaceMaterial.halo(glow), center: center, startRadius: 0, endRadius: 1.75 * radius)
            )
        }

        ctx.fill(
            circle(cx, cy, radius),
            with: .radialGradient(
                FaceMaterial.sun(phase),
                center: CGPoint(x: cx - 0.16 * radius, y: cy - 0.24 * radius),
                startRadius: 0,
                endRadius: 1.24 * radius
            )
        )
        var moon = ctx
        moon.clip(to: circle(cx, cy, radius + 0.6))
        moon.fill(
            circle(moonX, cy, radius * 1.004),
            with: .radialGradient(
                Gradient(colors: [Color(hex: 0x1E201C), Color(hex: 0x070807)]),
                center: CGPoint(x: moonX - 0.16 * radius, y: cy - 0.28 * radius),
                startRadius: 0,
                endRadius: 1.4 * radius
            )
        )

        if phase == .flow {
            let twinkle = 0.85 + 0.15 * sin(r.time * 1.3)
            let bead = polar(cx, cy, radius, -0.78)
            let light = Color(hex: 0xFFF6D8)
            ctx.blurred(8) { layer in
                layer.fill(circle(bead.x, bead.y, 11), with: .color(light.opacity(0.95 * twinkle)))
            }
            ctx.fill(circle(bead.x, bead.y, 3.4), with: .color(Color(hex: 0xFFFDF4)))
            var cross = Path()
            cross.move(to: CGPoint(x: bead.x - 26, y: bead.y))
            cross.addLine(to: CGPoint(x: bead.x + 26, y: bead.y))
            cross.move(to: CGPoint(x: bead.x, y: bead.y - 26))
            cross.addLine(to: CGPoint(x: bead.x, y: bead.y + 26))
            ctx.stroke(cross, with: .color(light.opacity(0.85 * twinkle)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
            ctx.stroke(circle(cx, cy, radius + 0.6), with: .color(Color(hex: 0xFFE7AE).opacity(0.9)), lineWidth: 1.2)
        }
    }
}
