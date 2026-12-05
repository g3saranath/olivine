import OlivineCore
import SwiftUI

/// Monochrome menu bar mark for each face. It tracks progress, so the icon alone shows how far along you are.
public struct FaceGlyph: View {
    let face: Face
    let phase: SessionSnapshot.Phase
    let progress: Double

    public init(face: Face, phase: SessionSnapshot.Phase, progress: Double) {
        self.face = face
        self.phase = phase
        self.progress = progress
    }

    /// How "full" the face is: rising through focus, complete in flow, falling through rest.
    private var level: CGFloat {
        switch phase {
        case .idle: 0
        case .focus: CGFloat(progress)
        case .flow: 1
        case .rest: 1 - CGFloat(progress)
        }
    }

    public var body: some View {
        Canvas { context, size in
            var context = context
            context.scaleBy(x: size.width / 16, y: size.height / 16)
            draw(context)
        }
        .accessibilityHidden(true)
    }

    private func draw(_ ctx: GraphicsContext) {
        let ink = GraphicsContext.Shading.color(.black)
        switch face {
        case .eclipse:
            let moonX: CGFloat = switch phase {
            case .idle: -6
            case .focus: 8 - (1 - CGFloat(progress)) * 12
            case .flow: 8
            case .rest: 8 + CGFloat(progress) * 12
            }
            ctx.drawLayer { layer in
                layer.fill(circle(8, 8, 6), with: ink)
                layer.blendMode = .destinationOut
                layer.fill(circle(moonX, 8, 5.4), with: ink)
            }
            ctx.stroke(circle(8, 8, 6), with: .color(.black.opacity(0.55)), lineWidth: 1.1)
        case .tide:
            ctx.stroke(Path(roundedRect: CGRect(x: 4.6, y: 1.4, width: 6.8, height: 13.2), cornerRadius: 3.4), with: ink, lineWidth: 1.2)
            var fluid = ctx
            fluid.clip(to: Path(roundedRect: CGRect(x: 6.2, y: 3, width: 3.6, height: 10), cornerRadius: 1.8))
            let height = 10 * max(0.12, level)
            fluid.fill(Path(CGRect(x: 6.2, y: 13 - height, width: 3.6, height: height)), with: ink)
        case .dotMatrix:
            let lit = Int((level * 9).rounded())
            for index in 0..<9 {
                let dot = circle(3 + CGFloat(index % 3) * 5, 3 + CGFloat(index / 3) * 5, 1.7)
                if index < lit { ctx.fill(dot, with: ink) } else { ctx.stroke(dot, with: ink, lineWidth: 0.9) }
            }
        case .growthRings:
            let fraction = phase == .idle ? 1 : (phase == .flow ? 1 : CGFloat(progress))
            var arc = Path()
            arc.addArc(center: CGPoint(x: 8, y: 8), radius: 6.3, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * Double(max(0.02, fraction))), clockwise: false)
            ctx.stroke(arc, with: .color(.black.opacity(phase == .idle ? 0.5 : 1)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            ctx.stroke(circle(8, 8, 3.6), with: ink, lineWidth: 1.2)
            ctx.fill(circle(8, 8, 1.2), with: ink)
        case .ascent:
            var mountain = Path()
            mountain.move(to: CGPoint(x: 1.5, y: 13.5))
            mountain.addLine(to: CGPoint(x: 6.2, y: 5))
            mountain.addLine(to: CGPoint(x: 8.8, y: 9.3))
            mountain.addLine(to: CGPoint(x: 10.6, y: 6.7))
            mountain.addLine(to: CGPoint(x: 14.5, y: 13.5))
            mountain.closeSubpath()
            ctx.stroke(mountain, with: ink, style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
            let marker: CGPoint = switch phase {
            case .idle: CGPoint(x: 2.4, y: 12)
            case .focus: CGPoint(x: 2.4 + 3.8 * CGFloat(progress), y: 12 - 7 * CGFloat(progress))
            case .flow: CGPoint(x: 6.2, y: 5)
            case .rest: CGPoint(x: 6.2 + 2.6 * CGFloat(progress), y: 5 + 4.3 * CGFloat(progress))
            }
            ctx.fill(circle(marker.x, marker.y, 1.7), with: ink)
        }
    }
}
