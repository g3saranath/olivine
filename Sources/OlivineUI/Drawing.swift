import OlivineCore
import SwiftUI

/// Inputs every face drawing receives. Faces draw in a 300 × 300 design space.
struct FaceRender {
    let snapshot: SessionSnapshot
    let tokens: OlivineTokens
    let bare: Bool
    /// Seconds for ambient motion; 0 when motion is off.
    let time: Double

    var phase: SessionSnapshot.Phase { snapshot.phase }
    var progress: CGFloat { CGFloat(snapshot.progress) }
}

/// Deterministic noise so stars, bubbles and rays stay put between frames.
struct SeededRandom {
    private var state: UInt32

    init(seed: UInt32) {
        state = seed
    }

    mutating func next() -> CGFloat {
        state &+= 0x6D2B_79F5
        var t = state
        t = (t ^ (t >> 15)) &* (1 | t)
        t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
        return CGFloat(t ^ (t >> 14)) / 4_294_967_296
    }
}

func polar(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ angle: CGFloat) -> CGPoint {
    CGPoint(x: cx + r * cos(angle), y: cy + r * sin(angle))
}

func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
}

func polyline(_ points: [CGPoint], closed: Bool = false) -> Path {
    var path = Path()
    guard let first = points.first else { return path }
    path.move(to: first)
    for point in points.dropFirst() { path.addLine(to: point) }
    if closed { path.closeSubpath() }
    return path
}

/// Smooth curve through `points` (Catmull-Rom), returned as a dense polyline.
func catmullRom(_ points: [CGPoint], segments: Int = 18) -> [CGPoint] {
    guard points.count > 1 else { return points }
    var out: [CGPoint] = []
    for i in 0..<(points.count - 1) {
        let p0 = points[max(0, i - 1)]
        let p1 = points[i]
        let p2 = points[i + 1]
        let p3 = points[min(points.count - 1, i + 2)]
        for j in 0..<segments {
            let t = CGFloat(j) / CGFloat(segments)
            let t2 = t * t
            let t3 = t2 * t
            func axis(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
                0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3)
            }
            out.append(CGPoint(x: axis(p0.x, p1.x, p2.x, p3.x), y: axis(p0.y, p1.y, p2.y, p3.y)))
        }
    }
    out.append(points[points.count - 1])
    return out
}

/// The leading part of a polyline covering `fraction` of its length.
func leading(_ points: [CGPoint], fraction: CGFloat) -> [CGPoint] {
    guard points.count > 1 else { return points }
    var lengths: [CGFloat] = [0]
    for i in 1..<points.count {
        lengths.append(lengths[i - 1] + hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y))
    }
    let target = lengths[lengths.count - 1] * min(1, max(0, fraction))
    var out = [points[0]]
    for i in 1..<points.count {
        if lengths[i] <= target {
            out.append(points[i])
        } else {
            let t = (target - lengths[i - 1]) / max(0.0001, lengths[i] - lengths[i - 1])
            out.append(CGPoint(
                x: points[i - 1].x + (points[i].x - points[i - 1].x) * t,
                y: points[i - 1].y + (points[i].y - points[i - 1].y) * t
            ))
            break
        }
    }
    return out
}

/// Physical materials. These stay the same in light and dark: brass is brass.
enum FaceMaterial {
    static func metal(_ phase: SessionSnapshot.Phase) -> Gradient {
        let colors: [UInt32] = switch phase {
        case .idle, .focus: [0x6E5020, 0xB88A3A, 0xF2D894, 0xC89A48, 0xE6C57A, 0x8C6A2A]
        case .flow: [0x8C6A2A, 0xE2B95E, 0xFFF0C2, 0xEDCB7A, 0xF8E2A6, 0xA88032]
        case .rest: [0x2F3824, 0x6F8250, 0xC2D29C, 0x7C8F58, 0x9FB27A, 0x3A4530]
        }
        let locations: [CGFloat] = [0, 0.2, 0.42, 0.58, 0.8, 1]
        return Gradient(stops: zip(colors, locations).map { .init(color: Color(hex: $0), location: $1) })
    }

    static func dome(_ phase: SessionSnapshot.Phase) -> Gradient {
        let colors: [UInt32] = switch phase {
        case .idle, .focus: [0xFFF1C4, 0xE2BC66, 0xB8893A, 0x7A5A22]
        case .flow: [0xFFF8E1, 0xF6DC97, 0xE5BE6C, 0xA88032]
        case .rest: [0xEEF5DA, 0xB4C68E, 0x7C8F58, 0x4A5838]
        }
        let locations: [CGFloat] = [0, 0.35, 0.75, 1]
        return Gradient(stops: zip(colors, locations).map { .init(color: Color(hex: $0), location: $1) })
    }

    static func sun(_ phase: SessionSnapshot.Phase) -> Gradient {
        let colors: [UInt32] = switch phase {
        case .idle, .focus: [0xFFF3CC, 0xEDCB7A, 0xD4A853, 0xA77A2C]
        case .flow: [0xFFF8E1, 0xF6DC97, 0xE5BE6C, 0xB8862F]
        case .rest: [0xF3F8E4, 0xC6D6A0, 0x8FA368, 0x5E6E43]
        }
        let locations: [CGFloat] = [0, 0.5, 0.85, 1]
        return Gradient(stops: zip(colors, locations).map { .init(color: Color(hex: $0), location: $1) })
    }

    static func glow(_ phase: SessionSnapshot.Phase) -> Color {
        switch phase {
        case .idle, .focus: Color(hex: 0xE5BE6C)
        case .flow: Color(hex: 0xFFE3A0)
        case .rest: Color(hex: 0xA3B87C)
        }
    }

    static func halo(_ color: Color) -> Gradient {
        Gradient(stops: [
            .init(color: color.opacity(0.6), location: 0),
            .init(color: color.opacity(0.16), location: 0.42),
            .init(color: color.opacity(0), location: 1),
        ])
    }
}

extension GraphicsContext {
    /// Draws into a blurred layer, for glows and soft shadows.
    func blurred(_ radius: CGFloat, _ draw: (inout GraphicsContext) -> Void) {
        drawLayer { layer in
            layer.addFilter(.blur(radius: radius))
            draw(&layer)
        }
    }
}
