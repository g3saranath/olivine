import OlivineCore
import SwiftUI

extension Color {
    public init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

/// Obsidian, olive and brass. Light values are tuned for alabaster so every text pair stays above 4.5:1,
/// and Increase Contrast pushes secondary text and accents further apart.
public struct OlivineTokens: Sendable {
    public let isDark: Bool
    public let canvas: Color
    public let surface: Color
    public let ink1: Color
    public let ink2: Color
    public let ink3: Color
    public let brass: Color
    public let brassInk: Color
    public let flow: Color
    public let olive: Color
    public let oliveInk: Color
    public let tick: Color
    public let tickFaint: Color
    public let hair: Color
    public let hair2: Color
    public let control: Color
    public let control2: Color
    public let dotOff: Color
    public let topo: Color
    public let topo2: Color
    public let glassBody: Color
    public let starOpacity: Double
    public let plate: [Color]

    public static func resolve(_ scheme: ColorScheme, contrast: ColorSchemeContrast = .standard) -> OlivineTokens {
        let high = contrast == .increased
        if scheme == .dark {
            let ink = Color(hex: 0xF5F3EE)
            return OlivineTokens(
                isDark: true,
                canvas: Color(hex: 0x0D0E0D),
                surface: Color(hex: 0x171916),
                ink1: ink,
                ink2: Color(hex: high ? 0xC9C8C0 : 0xA7A69E),
                ink3: Color(hex: high ? 0x9A9B94 : 0x75766F),
                brass: Color(hex: high ? 0xE5BE6C : 0xD4A853),
                brassInk: Color(hex: 0x0D0E0D),
                flow: Color(hex: 0xE5BE6C),
                olive: Color(hex: high ? 0xB7CA93 : 0xA3B87C),
                oliveInk: Color(hex: 0x0D0E0D),
                tick: ink.opacity(high ? 0.45 : 0.30),
                tickFaint: ink.opacity(high ? 0.22 : 0.13),
                hair: ink.opacity(high ? 0.16 : 0.08),
                hair2: ink.opacity(high ? 0.28 : 0.15),
                control: ink.opacity(0.07),
                control2: ink.opacity(0.13),
                dotOff: ink.opacity(0.05),
                topo: ink.opacity(high ? 0.2 : 0.12),
                topo2: ink.opacity(high ? 0.36 : 0.24),
                glassBody: Color.white.opacity(0.045),
                starOpacity: 1,
                plate: [Color(hex: 0x1B1D1A), Color(hex: 0x0C0D0C), Color(hex: 0x080908)]
            )
        }
        let ink = Color(hex: 0x111210)
        return OlivineTokens(
            isDark: false,
            canvas: Color(hex: 0xF6F5F0),
            surface: Color(hex: 0xEBE9E1),
            ink1: ink,
            ink2: Color(hex: high ? 0x3A3C36 : 0x52544D),
            ink3: Color(hex: high ? 0x6A6C65 : 0x8A8B84),
            brass: Color(hex: high ? 0x5E420C : 0x7A5612),
            brassInk: Color(hex: 0xF6F5F0),
            flow: Color(hex: high ? 0x6E4E10 : 0x8A6318),
            olive: Color(hex: high ? 0x34421F : 0x435429),
            oliveInk: Color(hex: 0xF6F5F0),
            tick: ink.opacity(high ? 0.45 : 0.30),
            tickFaint: ink.opacity(high ? 0.22 : 0.13),
            hair: ink.opacity(high ? 0.16 : 0.07),
            hair2: ink.opacity(high ? 0.28 : 0.14),
            control: ink.opacity(0.05),
            control2: ink.opacity(0.10),
            dotOff: ink.opacity(0.05),
            topo: ink.opacity(high ? 0.2 : 0.12),
            topo2: ink.opacity(high ? 0.36 : 0.24),
            glassBody: Color.white.opacity(0.55),
            starOpacity: 0,
            plate: [Color.white, Color(hex: 0xF3F1EA), Color(hex: 0xE9E6DC)]
        )
    }

    /// Brass for focus, bright brass for flow drift, olive for rest; neutral while paused.
    public func accent(_ phase: SessionSnapshot.Phase, paused: Bool = false) -> Color {
        if paused { return ink2 }
        return switch phase {
        case .idle, .focus: brass
        case .flow: flow
        case .rest: olive
        }
    }

    /// Text and glyphs drawn on top of an accent fill.
    public func accentInk(_ phase: SessionSnapshot.Phase, paused: Bool = false) -> Color {
        if paused { return canvas }
        return phase == .rest ? oliveInk : brassInk
    }

    public var plateGradient: RadialGradient {
        RadialGradient(colors: plate, center: .top, startRadius: 0, endRadius: 420)
    }
}

extension EnvironmentValues {
    public var olivine: OlivineTokens { .resolve(colorScheme, contrast: colorSchemeContrast) }
}
