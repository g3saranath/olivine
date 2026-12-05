import OlivineCore
import SwiftUI

/// The diamond, spark, ring and pause marks. Every state pairs colour with its own shape.
public struct StateGlyph: View {
    let phase: SessionSnapshot.Phase
    let paused: Bool
    let size: CGFloat
    let tint: Color?
    @Environment(\.olivine) private var tokens

    public init(_ phase: SessionSnapshot.Phase, paused: Bool = false, size: CGFloat = 11, tint: Color? = nil) {
        self.phase = phase
        self.paused = paused
        self.size = size
        self.tint = tint
    }

    public var body: some View {
        let color = tint ?? tokens.accent(phase, paused: paused)
        Group {
            if paused {
                PauseMark().fill(color)
            } else {
                switch phase {
                case .idle, .focus: Diamond().fill(color)
                case .flow: Spark().fill(color)
                case .rest: Circle().inset(by: size * 0.12).stroke(color, lineWidth: size * 0.2)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = rect.width * 0.075
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY + inset))
        path.addLine(to: CGPoint(x: rect.maxX - inset, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - inset))
        path.addLine(to: CGPoint(x: rect.minX + inset, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

struct Spark: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 12
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * s, y: rect.minY + y * s) }
        var path = Path()
        path.move(to: p(6, 0))
        path.addCurve(to: p(12, 6), control1: p(6.45, 3.1), control2: p(8.45, 5.1))
        path.addCurve(to: p(6, 12), control1: p(8.45, 6.9), control2: p(6.45, 8.9))
        path.addCurve(to: p(0, 6), control1: p(5.55, 8.9), control2: p(3.55, 6.9))
        path.addCurve(to: p(6, 0), control1: p(3.55, 5.1), control2: p(5.55, 3.1))
        path.closeSubpath()
        return path
    }
}

struct PauseMark: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width * 0.22
        let h = rect.height * 0.75
        let y = rect.midY - h / 2
        var path = Path()
        path.addRoundedRect(in: CGRect(x: rect.minX + rect.width * 0.18, y: y, width: w, height: h), cornerSize: CGSize(width: w / 3, height: w / 3))
        path.addRoundedRect(in: CGRect(x: rect.maxX - rect.width * 0.18 - w, y: y, width: w, height: h), cornerSize: CGSize(width: w / 3, height: w / 3))
        return path
    }
}

/// Glyph plus small-caps label, e.g. "◆ FOCUS · CODE".
public struct Eyebrow: View {
    let phase: SessionSnapshot.Phase
    let paused: Bool
    let text: String
    var size: CGFloat
    @Environment(\.olivine) private var tokens

    public init(_ phase: SessionSnapshot.Phase, paused: Bool = false, text: String, size: CGFloat = 10.5) {
        self.phase = phase
        self.paused = paused
        self.text = text
        self.size = size
    }

    public var body: some View {
        HStack(spacing: size * 0.55) {
            StateGlyph(phase, paused: paused, size: size)
            Text(text.uppercased())
                .font(.system(size: size, weight: .bold))
                .tracking(size * 0.11)
                .lineLimit(1)
        }
        .fixedSize()
        .foregroundStyle(tokens.accent(phase, paused: paused))
    }
}

extension SessionSnapshot {
    /// "Focus", "Flow", "Break", "Ready" or "Paused".
    public var label: String {
        if isPaused { return "Paused" }
        return switch phase {
        case .idle: "Ready"
        case .focus: "Focus"
        case .flow: "Flow"
        case .rest: restFinished ? "Break done" : "Break"
        }
    }
}
