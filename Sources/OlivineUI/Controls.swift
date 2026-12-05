import OlivineCore
import SwiftUI

/// Brass (or olive) for the one primary action on a surface; quiet glass for everything else.
public struct OlivineButtonStyle: ButtonStyle {
    public enum Kind: Sendable {
        case primary
        case secondary
    }

    let kind: Kind
    let phase: SessionSnapshot.Phase
    let paused: Bool
    let large: Bool
    let fill: Bool

    public init(_ kind: Kind, phase: SessionSnapshot.Phase = .focus, paused: Bool = false, large: Bool = false, fill: Bool = false) {
        self.kind = kind
        self.phase = phase
        self.paused = paused
        self.large = large
        self.fill = fill
    }

    public func makeBody(configuration: Configuration) -> some View {
        StyledLabel(configuration: configuration, style: self)
    }

    private struct StyledLabel: View {
        let configuration: Configuration
        let style: OlivineButtonStyle
        @Environment(\.olivine) private var tokens
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            let primary = style.kind == .primary
            let shape = RoundedRectangle(cornerRadius: style.large ? 11 : 14, style: .continuous)
            configuration.label
                .font(.system(size: style.large ? 13 : 12, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, style.large ? 13 : 11)
                .frame(minWidth: style.large ? 34 : 28, maxWidth: style.fill ? .infinity : nil, minHeight: style.large ? 34 : 28)
                .foregroundStyle(primary ? tokens.accentInk(style.phase, paused: style.paused) : tokens.ink1)
                .background(shape.fill(primary ? tokens.accent(style.phase, paused: style.paused) : tokens.control))
                .overlay(shape.strokeBorder(primary ? .clear : tokens.hair2, lineWidth: 0.5))
                .contentShape(shape)
                .opacity(isEnabled ? (configuration.isPressed ? 0.78 : 1) : 0.45)
        }
    }
}

/// Today's sessions as five-minute blocks: solid for focus, short for drift, round pips for breaks.
public struct LedgerStrip: View {
    let bands: [RingBand]
    var blockSize: CGSize
    @Environment(\.olivine) private var tokens

    public init(bands: [RingBand], blockSize: CGSize = CGSize(width: 5, height: 9)) {
        self.bands = bands
        self.blockSize = blockSize
    }

    public var body: some View {
        HStack(spacing: blockSize.width * 0.5) {
            ForEach(Array(bands.enumerated()), id: \.offset) { _, band in
                switch band.kind {
                case .focus, .drift:
                    let drift = band.kind == .drift
                    let count = max(1, Int((band.minutes / 5).rounded(.up)))
                    let filled = band.minutes * band.fraction
                    ForEach(0..<count, id: \.self) { index in
                        block(fill: min(1, max(0, (filled - Double(index) * 5) / 5)), drift: drift)
                    }
                case .rest:
                    pip(fill: band.fraction)
                        .padding(.horizontal, blockSize.width * 0.4)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Today's sessions")
    }

    private func block(fill: Double, drift: Bool) -> some View {
        let color = drift ? tokens.flow : tokens.brass
        let height = drift ? blockSize.height * 0.62 : blockSize.height
        return RoundedRectangle(cornerRadius: 1.4, style: .continuous)
            .strokeBorder(fill >= 1 ? .clear : (drift ? color : tokens.tick), lineWidth: 1)
            .background(alignment: .leading) {
                GeometryReader { geometry in
                    RoundedRectangle(cornerRadius: 1.4, style: .continuous)
                        .fill(color)
                        .frame(width: geometry.size.width * fill)
                }
            }
            .frame(width: blockSize.width, height: height)
    }

    private func pip(fill: Double) -> some View {
        Circle()
            .trim(from: 0, to: fill)
            .rotation(.degrees(-90))
            .fill(tokens.olive)
            .overlay(Circle().strokeBorder(tokens.olive, lineWidth: 1))
            .frame(width: blockSize.height * 0.72, height: blockSize.height * 0.72)
    }
}
