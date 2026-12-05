import AppKit
import OlivineCore
import OlivineUI
import SwiftUI

/// A length you can type exactly ("37", "1h 15m", "45:30"), nudge with ↑ and ↓, or step by a minute.
/// Typed values apply as soon as they read as a length, so the face previews them live.
struct LengthField: View {
    @Binding var length: TimeInterval
    var range: ClosedRange<TimeInterval> = Preferences.focusRange
    var title = "Length"
    var autofocus = false
    var onSubmit: () -> Void = {}

    @State private var text = ""
    @State private var invalid = false
    @FocusState private var focused: Bool
    @Environment(\.olivine) private var tokens

    var body: some View {
        HStack(spacing: 0) {
            stepper(-60, symbol: "minus", help: "One minute shorter")
            TextField(title, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .semibold))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .frame(width: 70)
                .focused($focused)
                .onSubmit {
                    commit()
                    onSubmit()
                }
                .onKeyPress(.upArrow) {
                    nudge(60)
                    return .handled
                }
                .onKeyPress(.downArrow) {
                    nudge(-60)
                    return .handled
                }
                .onChange(of: text) { _, new in applyWhileTyping(new) }
                .accessibilityLabel(title)
                .accessibilityValue(LengthWords.minutes(length))
            stepper(60, symbol: "plus", help: "One minute longer")
        }
        .frame(height: 28)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(tokens.control))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(invalid ? Color.red.opacity(0.8) : (focused ? tokens.brass : tokens.hair2), lineWidth: focused || invalid ? 1 : 0.5)
        )
        .onAppear {
            text = ClockText.countUp(length)
            if autofocus { focused = true }
        }
        .onChange(of: length) { _, new in
            if !focused { text = ClockText.countUp(new) }
        }
        .onChange(of: focused) { _, isFocused in
            if !isFocused { commit() }
        }
    }

    private func clamp(_ value: TimeInterval) -> TimeInterval {
        min(max(value, range.lowerBound), range.upperBound)
    }

    private func applyWhileTyping(_ new: String) {
        guard focused else { return }
        if let parsed = DurationInput.parse(new) {
            length = clamp(parsed)
            invalid = false
        } else {
            invalid = !new.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    private func commit() {
        if let parsed = DurationInput.parse(text) { length = clamp(parsed) }
        invalid = false
        text = ClockText.countUp(length)
    }

    private func nudge(_ delta: TimeInterval) {
        length = clamp((length / 60).rounded() * 60 + delta)
        invalid = false
        text = ClockText.countUp(length)
    }

    private func stepper(_ delta: TimeInterval, symbol: String, help: String) -> some View {
        Button { nudge(delta) } label: {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .frame(width: 24, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(tokens.ink2)
        .help(help)
        .accessibilityLabel(help)
    }
}

/// Turns two-finger scrolling over the face into minutes, with a trackpad tick per step.
@MainActor
final class ScrollDial {
    private var monitor: Any?
    private var accumulated: CGFloat = 0
    private var onStep: ((Int, Bool) -> Void)?

    func start(onStep: @escaping (Int, Bool) -> Void) {
        self.onStep = onStep
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
            return nil
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        accumulated = 0
    }

    private func handle(_ event: NSEvent) {
        // Physical direction, so "up" means more time whether or not natural scrolling is on.
        let delta = event.isDirectionInvertedFromDevice ? -event.scrollingDeltaY : event.scrollingDeltaY
        accumulated += event.hasPreciseScrollingDeltas ? delta : delta * 14
        let threshold: CGFloat = 14
        while abs(accumulated) >= threshold {
            let direction = accumulated > 0 ? 1 : -1
            accumulated -= CGFloat(direction) * threshold
            onStep?(direction, event.modifierFlags.contains(.option))
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
    }
}
