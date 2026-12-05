import OlivineCore
import SwiftUI

/// A face drawn at any size: `.full` adds the time and caption, `.bare` is the artwork alone
/// for thumbnails, widgets and the notch island.
public struct FaceView: View {
    public enum Style: Sendable {
        case full
        case bare
    }

    let face: Face
    let snapshot: SessionSnapshot
    let style: Style
    let motion: Bool
    let liveTime: Text?
    @Environment(\.olivine) private var tokens
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameter liveTime: A self-updating text (such as `Text(timerInterval:)` in a widget)
    ///   shown instead of the snapshot's time.
    public init(face: Face, snapshot: SessionSnapshot, style: Style = .full, motion: Bool = true, liveTime: Text? = nil) {
        self.face = face
        self.snapshot = snapshot
        self.style = style
        self.motion = motion
        self.liveTime = liveTime
    }

    /// Motion only while drifting or resting, never during focus, and never with Reduce Motion.
    private var animates: Bool {
        motion && !reduceMotion && !snapshot.isPaused && (snapshot.phase == .flow || snapshot.phase == .rest)
    }

    public var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            artwork
                .frame(width: side, height: side)
                .overlay(alignment: .topLeading) {
                    if style == .full {
                        textLayer(scale: side / 300)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(FaceCaption.spoken(for: face, snapshot))
    }

    private var artwork: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animates)) { timeline in
            let render = FaceRender(
                snapshot: snapshot,
                tokens: tokens,
                bare: style == .bare,
                time: animates ? timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600) : 0
            )
            Canvas { context, size in
                var context = context
                context.scaleBy(x: size.width / 300, y: size.height / 300)
                switch face {
                case .eclipse: EclipseArt.draw(context, render)
                case .tide: TideArt.draw(context, render)
                case .dotMatrix: DotMatrixArt.draw(context, render)
                case .growthRings: GrowthRingsArt.draw(context, render)
                case .ascent: AscentArt.draw(context, render)
                }
            }
            .opacity(snapshot.isPaused ? 0.55 : 1)
            .clipped()
        }
    }

    /// Each text sits in its own overlay on a fixed square, so baseline alignment never resizes the artwork.
    @ViewBuilder
    private func textLayer(scale s: CGFloat) -> some View {
        let caption = FaceCaption.text(for: face, snapshot)
        let square = Color.clear.frame(width: 300 * s, height: 300 * s)
        switch face {
        case .eclipse:
            square
                .overlay(alignment: .topLeading) { placed(time(46, s), baseline: 250, scale: s) }
                .overlay(alignment: .topLeading) { placed(serif(caption, 14, s), baseline: 277, scale: s) }
        case .tide:
            square
                .overlay(alignment: .topLeading) {
                    placed(Eyebrow(snapshot.phase, paused: snapshot.isPaused, text: snapshot.label, size: 10.5 * s), x: 164, baseline: 107, scale: s)
                }
                .overlay(alignment: .topLeading) { placed(time(40, s), x: 164, baseline: 152, scale: s) }
                .overlay(alignment: .topLeading) { placed(serif(caption, 14, s), x: 164, baseline: 178, scale: s) }
        case .dotMatrix:
            square
                .overlay(alignment: .topLeading) { placed(serif(caption, 14, s), baseline: 268, scale: s) }
        case .growthRings:
            square
                .overlay(alignment: .topLeading) {
                    placed(
                        Text(ClockText.duration(snapshot.todayFocused))
                            .font(.system(size: 32 * s, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(tokens.ink1),
                        baseline: 262,
                        scale: s
                    )
                }
                .overlay(alignment: .topLeading) { placed(serif(caption, 13, s), baseline: 284, scale: s) }
        case .ascent:
            square
                .overlay(alignment: .topLeading) {
                    placed(Eyebrow(snapshot.phase, paused: snapshot.isPaused, text: snapshot.label, size: 10.5 * s), x: 24, baseline: 43, scale: s)
                }
                .overlay(alignment: .topLeading) { placed(time(44, s), x: 24, baseline: 90, scale: s) }
                .overlay(alignment: .topLeading) { placed(serif(caption, 14, s), x: 24, baseline: 114, scale: s) }
        }
    }

    private func time(_ size: CGFloat, _ s: CGFloat) -> some View {
        (liveTime ?? Text(snapshot.timeText))
            .font(.system(size: size * s, weight: .semibold))
            .monospacedDigit()
            .tracking(-size * s * 0.028)
            .foregroundStyle(tokens.ink1)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func serif(_ text: String, _ size: CGFloat, _ s: CGFloat) -> some View {
        Text(text)
            .font(.system(size: size * s, design: .serif).italic())
            .foregroundStyle(tokens.ink2)
            .lineLimit(2)
    }

    /// Positions a view so its first baseline sits at `baseline` in the 300-point design space.
    /// With no `x` the view is centred.
    private func placed(_ content: some View, x: CGFloat? = nil, baseline: CGFloat, scale s: CGFloat) -> some View {
        content
            .multilineTextAlignment(x == nil ? .center : .leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: (300 - (x ?? 0) - (x == nil ? 0 : 4)) * s, alignment: x == nil ? .center : .leading)
            .alignmentGuide(.top) { $0[.firstTextBaseline] }
            .offset(x: (x ?? 0) * s, y: baseline * s)
    }
}

/// The plate a face sits on in thumbnails and pickers.
public struct FacePlate: View {
    var cornerRadius: CGFloat
    @Environment(\.olivine) private var tokens

    public init(cornerRadius: CGFloat = 16) {
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(tokens.plateGradient)
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(tokens.hair2, lineWidth: 0.5))
    }
}
