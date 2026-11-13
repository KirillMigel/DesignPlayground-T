import SwiftUI

struct AnimatedAmountView: View {
    let rawDigits: String
    var fontSize: CGFloat = 48
    var showsCursor = false

    private let formatter = AmountFormatter()

    private var renderItems: [RenderItem] {
        formatter.renderItems(fromRawDigits: rawDigits)
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(renderItems) { item in
                if item.id == .placeholder {
                    Text(String(item.char))
                        .font(.system(size: fontSize, weight: .bold, design: .rounded))
                        .transition(.placeholderDisappearUp)
                } else {
                    AnimatedDigitView(item: item, fontSize: fontSize)
                }
            }

            // Keep the cursor mounted while focus changes so it fades in the
            // moving input instead of transitioning out at its old position.
            PulsingAmountCursor(height: fontSize * 1.18)
                .opacity(showsCursor ? 1 : 0)
            Text("₽")
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
        }
        .frame(maxWidth: .infinity)
        // Keep the caret's HStack position tied to the animated amount width as
        // digits are inserted or removed, instead of jumping to the final edge.
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: rawDigits)
        // Resolve the input's movement once, outside the cursor's pulse animator.
        .geometryGroup()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Сумма")
        .accessibilityValue(renderItems.map { String($0.char) }.joined() + " рублей")
    }
}

private struct PulsingAmountCursor: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let height: CGFloat

    var body: some View {
        let cursor = RoundedRectangle(cornerRadius: 2)
            .fill(Color(red: 66.0 / 255.0, green: 139.0 / 255.0, blue: 249.0 / 255.0))
            .frame(width: 2, height: height)
            .accessibilityHidden(true)

        if reduceMotion {
            cursor
        } else {
            cursor.phaseAnimator([false, true]) { view, isFading in
                view.opacity(isFading ? 0 : 1)
            } animation: { _ in
                .easeInOut(duration: 0.65)
            }
        }
    }
}

private struct AnimatedDigitView: View {
    let item: RenderItem
    let fontSize: CGFloat

    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(String(item.char))
            .font(.system(size: fontSize, weight: .bold, design: .rounded))
            .modifier(DigitAppearModifier(progress: (appeared || reduceMotion) ? 1 : 0))
            .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7), value: appeared)
            .transition(.asymmetric(
                insertion: .identity,
                removal: .digitAppear
            ))
            .onAppear {
                appeared = true
            }
    }
}
