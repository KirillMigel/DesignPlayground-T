import SwiftUI
import UIKit

/// Stateless input callbacks let each experiment own its amount and validation.
struct NumericKeyboard: View {
    var foreground: Color = Color(red: 0.2, green: 0.2, blue: 0.2)
    var deleteImage: Image = Image(systemName: "delete.left")
    let onNumber: (Int) -> Void
    let onDelete: () -> Void
    var onDecimal: () -> Void = {}

    @State private var haptic = UIImpactFeedbackGenerator(style: .rigid)
    private let rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], [",", "0", "delete"]]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            if let number = Int(key) { onNumber(number) }
                            else if key == "delete" { onDelete() }
                            else { onDecimal() }
                        } label: {
                            Group {
                                if key == "delete" {
                                    deleteImage.resizable().scaledToFit().frame(width: 28, height: 28)
                                } else {
                                    Text(key).font(.system(size: 28, weight: .semibold, design: .rounded))
                                }
                            }
                            .foregroundStyle(foreground)
                            .frame(width: 80, height: 64)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(NumericKeyPressStyle {
                            haptic.impactOccurred(intensity: 0.6)
                            haptic.prepare()
                        })
                        .accessibilityLabel(key == "delete" ? "Удалить" : key)
                        .accessibilityIdentifier("numeric-key-" + key)
                        if key != row.last { Spacer(minLength: 0) }
                    }
                }
            }
        }
        .padding(.top, 4)
        .padding(.horizontal, 36)
        .onAppear { haptic.prepare() }
    }
}

private struct NumericKeyPressStyle: ButtonStyle {
    let onPress: () -> Void
    func makeBody(configuration: Configuration) -> some View {
        PressFeedback(configuration: configuration, onPress: onPress)
    }

    private struct PressFeedback: View {
        let configuration: Configuration
        let onPress: () -> Void
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var scale: CGFloat = 1
        @State private var opacity = 0.0
        @State private var pressStart = Date.distantPast
        @State private var releaseTask: Task<Void, Never>?

        var body: some View {
            configuration.label
                .background(Capsule().fill(.gray.opacity(opacity)))
                .scaleEffect(reduceMotion ? 1 : scale)
                .onChange(of: configuration.isPressed) { _, pressed in
                    releaseTask?.cancel()
                    if pressed {
                        pressStart = .now
                        onPress()
                        withAnimation(.easeOut(duration: 0.15)) {
                            scale = 1.2
                            opacity = 0.1
                        }
                    } else {
                        // Complete the press phase even for a very quick tap.
                        let remaining = max(0, 0.15 - Date.now.timeIntervalSince(pressStart))
                        releaseTask = Task { @MainActor in
                            do { try await Task.sleep(for: .seconds(remaining)) }
                            catch { return }
                            guard !Task.isCancelled else { return }
                            withAnimation(.easeOut(duration: 0.15)) {
                                scale = 1
                                opacity = 0
                            }
                        }
                    }
                }
                .onDisappear { releaseTask?.cancel() }
        }
    }
}
