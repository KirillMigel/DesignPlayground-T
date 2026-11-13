import SwiftUI
import UIKit

// UIAlertController chooses a horizontal layout for two short actions.
// Present this Figma-sized dialog over the whole screen, including the sheet behind it.
struct InstallmentRemovalAlertPresenter: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onConfirm: () -> Void

    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        return controller
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func updateUIViewController(_ controller: UIViewController, context: Context) {
        guard isPresented, context.coordinator.alert == nil,
              controller.view.window != nil else { return }
        let coordinator = context.coordinator
        let alert = UIHostingController(rootView: InstallmentRemovalAlert { confirmed in
            guard let alert = coordinator.alert, !coordinator.isDismissing else { return }
            coordinator.isDismissing = true
            alert.dismiss(animated: !UIAccessibility.isReduceMotionEnabled) {
                coordinator.alert = nil
                coordinator.isDismissing = false
                isPresented = false
                if confirmed { onConfirm() }
            }
        })
        alert.view.backgroundColor = .clear
        alert.view.accessibilityViewIsModal = true
        alert.modalPresentationStyle = .overFullScreen
        alert.modalTransitionStyle = .crossDissolve
        coordinator.alert = alert
        controller.present(alert, animated: !UIAccessibility.isReduceMotionEnabled)
    }

    static func dismantleUIViewController(_ controller: UIViewController, coordinator: Coordinator) {
        coordinator.alert?.dismiss(animated: false)
        coordinator.alert = nil
    }

    final class Coordinator {
        var alert: UIViewController?
        var isDismissing = false
    }
}

private struct InstallmentRemovalAlert: View {
    var onAction: (Bool) -> Void
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.2)
            Color(red: 41 / 255, green: 41 / 255, blue: 58 / 255).opacity(0.23)

            VStack(spacing: 10) {
                Text("Точно хотите отменить\nрассрочку?")
                    .font(.system(.body, weight: .semibold))
                    .tracking(-0.41)
                    .foregroundStyle(Color(white: 0.2))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)

                VStack(spacing: 10) {
                    Button { onAction(true) } label: {
                        Text("Да, отменить")
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(.white)
                            .background(Color(red: 0, green: 136 / 255, blue: 1), in: Capsule())
                    }
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("installment-removal-confirm")

                    Button(role: .cancel) { onAction(false) } label: {
                        Text("Оставить")
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(.black)
                            .background(Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255)
                                .opacity(0.16), in: Capsule())
                    }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("installment-removal-keep")
                }
                .font(.system(.body, weight: .medium))
                .tracking(-0.43)
                .buttonStyle(AlertActionStyle())
            }
            .padding(14)
            .frame(width: 270)
            .background {
                if reduceTransparency {
                    RoundedRectangle(cornerRadius: 34).fill(Color(uiColor: .systemGray6))
                }
            }
            .glassEffect(.regular, in: .rect(cornerRadius: 34))
            .shadow(color: .black.opacity(0.08), radius: 20, y: 5)
            .padding(20)
        }
        .ignoresSafeArea()
        .preferredColorScheme(.light)
        .onAppear { titleFocused = true }
        .accessibilityAction(.escape) { onAction(false) }
    }
}

private struct AlertActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
