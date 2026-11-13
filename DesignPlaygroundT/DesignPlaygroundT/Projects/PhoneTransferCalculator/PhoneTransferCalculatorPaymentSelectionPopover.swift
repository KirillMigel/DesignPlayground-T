import SwiftUI
import UIKit

/// Keeps Figma's menu origin on the chip while UIKit supplies the Liquid Glass
/// surface, source-based zoom animation, and outside-tap dismissal.
struct PhoneTransferCalculatorPaymentSelectionPopover<Source: View, MenuContent: View>: View {
    @Binding var isPresented: Bool
    var onDismiss: () -> Void
    @ViewBuilder var source: () -> Source
    @ViewBuilder var menu: () -> MenuContent

    var body: some View {
        // Keep the real chip in its parent's SwiftUI hierarchy so every narrowing,
        // label, blur, and fade animation is shared with the other suggestions.
        source()
            .overlay {
                PhoneTransferCalculatorPaymentSelectionMenuAnchor(isPresented: $isPresented, onDismiss: onDismiss, source: source, menu: menu)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

/// A resting-chip replica used only while UIKit animates the menu. It never
/// participates in the suggestions' entrance or collapse.
private struct PhoneTransferCalculatorPaymentSelectionMenuAnchor<Source: View, MenuContent: View>: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onDismiss: () -> Void
    @ViewBuilder var source: () -> Source
    @ViewBuilder var menu: () -> MenuContent

    func makeCoordinator() -> Coordinator { Coordinator(popover: self) }

    func makeUIViewController(context: Context) -> UIHostingController<Source> {
        let controller = UIHostingController(rootView: source())
        controller.view.backgroundColor = .clear
        controller.view.alpha = 0
        return controller
    }

    func updateUIViewController(_ controller: UIHostingController<Source>, context: Context) {
        context.coordinator.popover = self
        if context.coordinator.presentedController == nil {
            controller.rootView = source()
        }
        if isPresented {
            context.coordinator.present(from: controller)
        } else {
            context.coordinator.dismiss()
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: UIHostingController<Source>, context: Context) -> CGSize? {
        CGSize(width: 168, height: 38)
    }

    static func dismantleUIViewController(_ controller: UIHostingController<Source>, coordinator: Coordinator) {
        coordinator.presentedController?.dismiss(animated: false)
    }

    final class Coordinator: NSObject, UIPopoverPresentationControllerDelegate {
        var popover: PhoneTransferCalculatorPaymentSelectionMenuAnchor
        weak var presentedController: UIViewController?
        private weak var sourceController: UIHostingController<Source>?
        private var isDismissing = false

        init(popover: PhoneTransferCalculatorPaymentSelectionMenuAnchor) { self.popover = popover }

        func present(from source: UIHostingController<Source>) {
            guard presentedController == nil, source.view.window != nil else { return }

            sourceController = source
            // UIKit reads the UIView's shape, not the Capsule drawn inside SwiftUI.
            // An opaque, clipped capsule prevents a rectangular edge from flashing
            // when the Liquid Glass surface merges back into the chip.
            // White matches the screen beneath the translucent SwiftUI fill.
            source.view.backgroundColor = .white
            source.view.layer.cornerRadius = 19
            source.view.clipsToBounds = true
            source.view.alpha = 1

            let controller = UIHostingController(rootView: popover.menu())
            // The system popover already has a regular Liquid Glass background.
            // A second material inside it obscures the content beneath the menu.
            controller.view.backgroundColor = .clear
            controller.overrideUserInterfaceStyle = .light
            controller.modalPresentationStyle = .popover
            controller.preferredContentSize = CGSize(width: 343, height: 140)
            controller.preferredTransition = .zoom { [weak source] _ in source?.view }

            guard let presentation = controller.popoverPresentationController else { return }
            presentation.delegate = self
            presentation.sourceView = source.view
            // Figma aligns the menu's top-left with the chip's top-left.
            // Allow overlap and suppress the arrow instead of placing it above/below.
            presentation.sourceRect = CGRect(origin: .zero, size: controller.preferredContentSize)
            presentation.canOverlapSourceViewRect = true
            presentation.permittedArrowDirections = []
            presentation.popoverLayoutMargins = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)

            presentedController = controller
            source.present(controller, animated: true)
        }

        func dismiss() {
            guard let controller = presentedController, !isDismissing else { return }
            isDismissing = true
            controller.dismiss(animated: true) { [weak self] in
                self?.finishDismissal()
            }
        }

        func popoverPresentationControllerDidDismissPopover(_ popoverPresentationController: UIPopoverPresentationController) {
            finishDismissal()
        }

        private func finishDismissal() {
            presentedController = nil
            isDismissing = false
            // Reveal the real SwiftUI chip after the native zoom has landed.
            if let source = sourceController {
                source.view.alpha = 0
            }
            sourceController = nil
            popover.isPresented = false
            popover.onDismiss()
        }

        func adaptivePresentationStyle(for controller: UIPresentationController) -> UIModalPresentationStyle { .none }

        func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { .none }
    }
}
