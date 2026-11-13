import SwiftUI
import UIKit

/// A system popover allows Figma's menu width while retaining iOS presentation,
/// Liquid Glass, outside-tap dismissal, and accessibility behavior.
struct PhoneTransferCalculatorAccessoriesMenu: UIViewRepresentable {
    var addPostcard: () -> Void
    var addMessage: () -> Void
    var payInInstallments: () -> Void
    var addLoanAgreement: () -> Void

    fileprivate var items: [TransferMenuItem] {
        [
            .init(title: "Добавить открытку", image: "PhoneTransferCalculator-PhoneTransfer-menu-gift-blue", action: addPostcard),
            .init(title: "Добавить сообщение", image: "PhoneTransferCalculator-PhoneTransfer-menu-message-blue", action: addMessage),
            .init(title: "В рассрочку по кредитке", image: "PhoneTransferCalculator-PhoneTransfer-menu-installment-blue", action: payInInstallments),
            .init(title: "Добавить договор\nзайма", image: "PhoneTransferCalculator-PhoneTransfer-menu-agreement-blue", action: addLoanAgreement)
        ]
    }

    func makeCoordinator() -> Coordinator { Coordinator(menu: self) }

    func makeUIView(context: Context) -> UIButton {
        let button = UIButton(type: .system)
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16)).image { _ in
            UIImage(named: "PhoneTransferCalculator-PhoneTransfer-plus")?.draw(in: CGRect(x: 0, y: 0, width: 16, height: 16))
        }
        button.setImage(icon.withRenderingMode(.alwaysTemplate), for: .normal)
        button.tintColor = UIColor(white: 0.2, alpha: 1)
        // The zoom snapshot must include the button's circular surface, not only
        // its icon over the separate SwiftUI chip silhouette.
        let neutral = UIColor(named: "PhoneTransferCalculator-PhoneTransfer-background-neutral-1") ?? .secondarySystemBackground
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        neutral.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        // Flatten the translucent token over the white screen so it doesn't
        // darken when drawn over the matching Canvas circle during chip entry.
        button.backgroundColor = UIColor(
            red: 1 + (red - 1) * alpha,
            green: 1 + (green - 1) * alpha,
            blue: 1 + (blue - 1) * alpha,
            alpha: 1
        )
        button.layer.cornerRadius = 19
        button.clipsToBounds = true
        button.accessibilityLabel = "Добавить"
        button.accessibilityIdentifier = "transfer-add-menu"
        button.addAction(UIAction { [weak coordinator = context.coordinator, weak button] _ in
            guard let button else { return }
            coordinator?.present(from: button)
        }, for: .primaryActionTriggered)
        return button
    }

    func updateUIView(_ button: UIButton, context: Context) {
        context.coordinator.menu = self
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIButton, context: Context) -> CGSize? {
        CGSize(width: 38, height: 38)
    }

    static func dismantleUIView(_ uiView: UIButton, coordinator: Coordinator) {
        coordinator.presentedController?.dismiss(animated: false)
    }

    final class Coordinator: NSObject, UIPopoverPresentationControllerDelegate {
        var menu: PhoneTransferCalculatorAccessoriesMenu
        weak var presentedController: UIViewController?

        init(menu: PhoneTransferCalculatorAccessoriesMenu) { self.menu = menu }

        func present(from button: UIButton) {
            guard presentedController == nil, let window = button.window else { return }
            var responder: UIResponder? = button
            while responder != nil, !(responder is UIViewController) { responder = responder?.next }
            guard let presenter = responder as? UIViewController else { return }

            let typeScale = UIFont.preferredFont(forTextStyle: .body).pointSize / 17
            let width = min(293 * typeScale, window.bounds.width - 32)
            let content = PhoneTransferCalculatorMenuContent(items: menu.items, width: width) { [weak self] item in
                self?.presentedController?.dismiss(animated: true, completion: item.action)
            }
            let controller = UIHostingController(rootView: content)
            controller.view.backgroundColor = .clear
            controller.overrideUserInterfaceStyle = .light
            controller.modalPresentationStyle = .popover
            // Use the actual plus for both directions of the native zoom. The
            // larger sourceRect below controls placement, not the animation source.
            controller.preferredTransition = .zoom { [weak button] _ in button }
            controller.preferredContentSize = controller.sizeThatFits(in: CGSize(width: width, height: 600))

            guard let popover = controller.popoverPresentationController else { return }
            popover.delegate = self
            popover.sourceView = button
            // Align the menu over the plus, matching Figma's -8pt/-3pt origin.
            popover.sourceRect = CGRect(origin: CGPoint(x: -8, y: -3), size: controller.preferredContentSize)
            popover.permittedArrowDirections = []
            popover.canOverlapSourceViewRect = true
            popover.popoverLayoutMargins = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
            presentedController = controller
            presenter.present(controller, animated: true)
        }

        func adaptivePresentationStyle(for controller: UIPresentationController) -> UIModalPresentationStyle {
            .none
        }

        func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle {
            .none
        }
    }
}

fileprivate struct TransferMenuItem {
    let title: String
    let image: String
    let action: () -> Void

    var iconSize: CGSize {
        switch image {
        case "PhoneTransferCalculator-PhoneTransfer-menu-gift-blue": CGSize(width: 20, height: 20)
        case "PhoneTransferCalculator-PhoneTransfer-menu-message-blue": CGSize(width: 21, height: 18.5)
        case "PhoneTransferCalculator-PhoneTransfer-menu-installment-blue": CGSize(width: 18, height: 18)
        default: CGSize(width: 16, height: 22)
        }
    }
}

private struct PhoneTransferCalculatorMenuContent: View {
    let items: [TransferMenuItem]
    let width: CGFloat
    let select: (TransferMenuItem) -> Void
    @ScaledMetric(relativeTo: .body) private var iconSize = 24.0
    @ScaledMetric(relativeTo: .body) private var iconColumnWidth = 40.0
    @ScaledMetric(relativeTo: .body) private var rowHeight = 56.0
    @ScaledMetric(relativeTo: .body) private var tracking = -0.41

    var body: some View {
        VStack(spacing: 8) {
            ForEach(items, id: \.title) { item in
                Button { select(item) } label: {
                    HStack(spacing: 16) {
                        Image(item.image)
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: item.iconSize.width * iconSize / 24, height: item.iconSize.height * iconSize / 24)
                            .foregroundStyle(Color(red: 66 / 255, green: 139 / 255, blue: 249 / 255))
                            .frame(width: iconColumnWidth, height: iconColumnWidth)
                            .background(Color(red: 66 / 255, green: 139 / 255, blue: 249 / 255).opacity(0.08), in: Circle())
                            .accessibilityHidden(true)
                        Text(item.title)
                            .font(.body)
                            .tracking(tracking)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: rowHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(width: width)
        .foregroundStyle(Color(white: 0.2))
        .fixedSize(horizontal: false, vertical: true)
    }
}
