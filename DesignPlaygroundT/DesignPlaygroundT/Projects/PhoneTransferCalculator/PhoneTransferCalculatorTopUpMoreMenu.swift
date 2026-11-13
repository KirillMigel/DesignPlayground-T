import SwiftUI
import UIKit

struct PhoneTransferCalculatorTopUpMoreMenu: UIViewRepresentable {
    func makeUIView(context: Context) -> UIButton {
        var configuration = UIButton.Configuration.glass()
        configuration.cornerStyle = .capsule
        configuration.contentInsets = .zero
        configuration.image = UIImage(named: "PhoneTransferCalculator-PhoneTransfer-more")
        configuration.baseForegroundColor = UIColor(white: 0.2, alpha: 1)
        configuration.indicator = .none

        let button = UIButton(configuration: configuration)
        button.accessibilityLabel = "Ещё"
        button.accessibilityIdentifier = "top-up-more"
        button.showsMenuAsPrimaryAction = true
        button.menu = UIMenu(children: [
            action("Настроить\nпереводы", image: "PhoneTransferCalculator-PhoneTransfer-menu-transfers"),
            action("Настроить\nавтопополнение", image: "PhoneTransferCalculator-PhoneTransfer-menu-auto-top-up"),
            action("Показать баланс\nсчета в Альфа-Банк", image: "PhoneTransferCalculator-PhoneTransfer-menu-balance")
        ])
        return button
    }

    func updateUIView(_ button: UIButton, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIButton, context: Context) -> CGSize? {
        CGSize(width: 44, height: 44)
    }

    private func action(_ title: String, image: String) -> UIAction {
        UIAction(title: title, image: UIImage(named: image)) { _ in
            // Destination screens are outside this menu prototype.
        }
    }
}
