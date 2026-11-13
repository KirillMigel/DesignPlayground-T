import SwiftUI

/// Main 8.0 — Figma 6874:25344. Measurements exclude the system status bar.
struct PhoneTransferCalculatorHomeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var activeAmountFlow: PhoneTransferCalculatorFlow?
    @State private var searchText = ""
    @State private var notice: String?

    private let primary = Color("PhoneTransferCalculator-PhoneTransfer-text-primary")
    private let secondary = Color("PhoneTransferCalculator-PhoneTransfer-text-secondary")
    private let accent = Color("PhoneTransferCalculator-PhoneTransfer-background-accent-2")

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                notifications
                VStack(spacing: 0) {
                    header
                    pageIndicator
                    balance
                    wallet
                    accounts
                }
                .background(.white)
                .clipShape(.rect(topLeadingRadius: 32, topTrailingRadius: 32))
            }
            .background(.black)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) { tabBar }
        // Keep the system status-bar area neutral, including behind presented sheets.
        .background(Color.white.ignoresSafeArea())
        .foregroundStyle(primary)
        .buttonStyle(.plain)
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(.light)
        .sheet(item: $activeAmountFlow) { flow in
            PhoneTransferCalculatorView(flow: flow)
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
                .presentationCornerRadius(38)
        }
        .alert("Демонстрация", isPresented: Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } }
        )) {
            Button("Понятно", role: .cancel) { notice = nil }
        } message: {
            Text(notice ?? "")
        }
    }

    private var notifications: some View {
        Button { notice = "Новых уведомлений нет" } label: {
            HStack(spacing: 2) {
                artwork("bell", template: true).frame(width: 28, height: 28)
                Text("Все уведомления")
                    .font(.system(size: 15))
                    .tracking(-0.24)
                    .padding(.trailing, 4)
            }
            .frame(height: 28)
            .frame(maxWidth: .infinity)
            .padding(.top, 14)
            .padding(.bottom, 12)
            .background(.white)
            .clipShape(.rect(bottomLeadingRadius: 32, bottomTrailingRadius: 32))
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier("transfer-home-notifications")
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button { dismiss() } label: {
                Image("PhoneTransferCalculator-TransferHome-avatar")
                    .resizable().scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(.circle)
                    .overlay(alignment: .topLeading) {
                        artwork("badge-outline")
                            .overlay { artwork("badge") }
                            .offset(x: 28, y: 28)
                    }
            }
            .accessibilityLabel("Вернуться к экспериментам")

            HStack(spacing: 3) {
                artwork("search", template: true).foregroundStyle(secondary)
                TextField("Поиск", text: $searchText, prompt: Text("Поиск").foregroundStyle(secondary))
                    .font(.system(size: 17))
                    .tracking(-0.41)
                    .tint(accent)
            }
            .padding(.leading, 4)
            .padding(.trailing, 8)
            .frame(height: 44)
            .background(Color(red: 0, green: 16 / 255, blue: 36 / 255).opacity(0.06), in: .rect(cornerRadius: 10))

            Button { notice = "Подарки и предложения" } label: {
                artwork("gift")
                    .frame(width: 44, height: 44)
                    .background(Color(red: 117 / 255, green: 70 / 255, blue: 247 / 255).opacity(0.12), in: .circle)
            }
            .accessibilityLabel("Подарки")
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 20)
    }

    private var pageIndicator: some View {
        let dots = ["dot-active", "dot", "dot", "dot", "dot-small", "dot-tiny"]
        return HStack(spacing: 9) {
            ForEach(dots.indices, id: \.self) { index in artwork(dots[index]) }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Страница 1 из 6")
    }

    private var balance: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                artwork("crown")
                Text("1 305 ₽")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(-0.08)
                    .padding(.horizontal, 2)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
            .frame(height: 20)
            .background(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.36)], startPoint: .leading, endPoint: .trailing), in: .capsule)
            Text(PhoneTransferCalculatorData.blackAccountBalance)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .tracking(0.357)
        }
        .padding(.top, 50)
        .frame(maxWidth: .infinity)
        .frame(height: 191, alignment: .top)
        .accessibilityElement(children: .combine)
    }

    private var bankCard: some View {
        Image("PhoneTransferCalculator-TransferHome-card")
            .resizable().scaledToFill()
            .frame(width: 210, height: 133)
            .clipShape(.rect(cornerRadius: 24))
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }

    /// The full card continues behind the wallet. Its original artwork supplies
    /// the curved silhouette, translucent fills, lip stroke, and soft shadow.
    private var wallet: some View {
        ZStack(alignment: .top) {
            bankCard
            ZStack(alignment: .top) {
                Color.white
                bankCard
            }
            .frame(width: 321, height: 176)
            .compositingGroup()
            // Figma's 48-point background blur exports as a 24-point Gaussian blur.
            .blur(radius: 24, opaque: true)
            .mask(alignment: .bottom) {
                Canvas { context, size in
                    context.addFilter(.alphaThreshold(min: 0.5, color: .white))
                    context.draw(Image("PhoneTransferCalculator-TransferHome-wallet"), in: CGRect(origin: .zero, size: size))
                }
                .frame(width: 321, height: 125.815)
            }
            .allowsHitTesting(false)

            Image("PhoneTransferCalculator-TransferHome-wallet")
                .resizable()
                .frame(width: 321, height: 125.815)
                .frame(height: 176, alignment: .bottom)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            actions.padding(.top, 68)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 176)
    }

    private var actions: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                action("Пополнить", icon: "plus") { activeAmountFlow = .topUp }
                    .accessibilityIdentifier("transfer-home-top-up")
                action("Сканировать", icon: "scan") { notice = "Сканирование QR-кода" }
                action("Перевести", icon: "send-arrow") { activeAmountFlow = .phoneTransfer }
                    .accessibilityIdentifier("transfer-home-send")
                action("Между счетами", icon: "between-accounts", fadingLabel: true) { activeAmountFlow = .betweenAccounts }
                    .accessibilityIdentifier("transfer-home-between-accounts")
                Button { activeAmountFlow = .phoneTransfer } label: {
                    VStack(spacing: 8) {
                        Image("PhoneTransferCalculator-TransferHome-recipient")
                            .resizable().scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(.circle)
                        actionLabel("Игорь Б.")
                    }
                    .frame(width: 85)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Перевести Игорю Б.")
                .accessibilityIdentifier("transfer-home-recipient")
                action("Настроить", icon: "pencil", elevated: false) { notice = "Настройка главного экрана" }
                    .accessibilityIdentifier("transfer-home-customize")
            }
            .padding(.horizontal, 12)
            .padding(.top, 20)
            .padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .frame(height: 108)
        .accessibilityIdentifier("transfer-home-actions")
    }

    private func action(_ title: String, icon: String, elevated: Bool = true, fadingLabel: Bool = false, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            VStack(spacing: 8) {
                artwork(icon, template: elevated)
                    .frame(width: 28, height: 28)
                    .frame(width: 56, height: 56)
                    .background(elevated ? .white : Color("PhoneTransferCalculator-PhoneTransfer-background-neutral-1"), in: .circle)
                    .shadow(color: .black.opacity(elevated ? 0.1 : 0), radius: 10, y: 5)
                actionLabel(title)
                    .mask {
                        LinearGradient(stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: 0.85065),
                            .init(color: fadingLabel ? .clear : .black, location: 1)
                        ], startPoint: .leading, endPoint: .trailing)
                    }
            }
            .frame(width: 85)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
    }

    private func actionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13))
            .tracking(-0.08)
            .lineLimit(1)
            .frame(height: 16)
    }

    private var accounts: some View {
        VStack(spacing: 20) {
            Button { notice = "История операций" } label: {
                HStack(spacing: 16) {
                    accountText("Операции", subtitle: "Траты в апреле 26 257 ₽")
                    Spacer(minLength: 0)
                    HStack(alignment: .bottom, spacing: 6) {
                        expenseBar("fuel", height: 24, color: Color(red: 25 / 255, green: 127 / 255, blue: 200 / 255).opacity(0.08))
                        expenseBar("roller", height: 36, color: Color(red: 106 / 255, green: 203 / 255, blue: 145 / 255).opacity(0.15))
                        expenseBar("food", height: 48, color: Color(red: 239 / 255, green: 115 / 255, blue: 167 / 255).opacity(0.1))
                    }
                }
                .padding(.horizontal, 20)
                .frame(height: 80)
                .modifier(TransferHomeCardSurface())
            }
            .accessibilityIdentifier("transfer-home-operations")

            Button { notice = "Кэшбэк и бонусы" } label: {
                HStack {
                    Text("Кэшбэк\nи бонусы")
                        .font(.system(size: 17, weight: .bold))
                        .tracking(-0.41)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    HStack(spacing: 6) {
                        ForEach(1...3, id: \.self) { index in
                            Image("PhoneTransferCalculator-TransferHome-partner\(index)")
                                .resizable().scaledToFill()
                                .frame(width: 32, height: 32)
                                .clipShape(.rect(cornerRadius: 10))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .frame(height: 76)
                .modifier(TransferHomeCardSurface())
            }
            account("120 000 ₽", subtitle: "Накопления", icon: "savings")
            account("Кредиты", subtitle: "Деньги от банка и рейтинг", icon: "credit")
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 24)
    }

    private func accountText(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 17, weight: .bold)).tracking(-0.41)
            Text(subtitle).font(.system(size: 15)).tracking(-0.24).lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func expenseBar(_ name: String, height: CGFloat, color: Color) -> some View {
        artwork(name)
            .frame(width: 24, height: 24)
            .frame(height: height, alignment: .bottom)
            .background(color, in: .rect(cornerRadius: 8))
    }

    private func account(_ title: String, subtitle: String, icon: String) -> some View {
        Button { notice = subtitle } label: {
            HStack(spacing: 16) {
                artwork(icon)
                    .frame(width: 40, height: 40)
                    .background(accent, in: .rect(cornerRadius: 12))
                accountText(title, subtitle: subtitle)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .frame(height: 80)
            .modifier(TransferHomeCardSurface())
        }
    }

    // The reference explicitly uses a flat tab bar; retain the system home indicator.
    private var tabBar: some View {
        HStack(spacing: 0) {
            tab("Главная", icon: "home", selected: true)
            tab("Платежи", icon: "payments")
            tab("Город", icon: "city")
            tab("Чат", icon: "chat")
            tab("Витрина", icon: "catalog")
        }
        .frame(height: 50)
        .background {
            Rectangle().fill(.ultraThinMaterial)
                .overlay(Color(red: 246 / 255, green: 247 / 255, blue: 248 / 255).opacity(0.8))
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            Color(red: 0, green: 16 / 255, blue: 36 / 255).opacity(0.12).frame(height: 0.5)
        }
    }

    private func tab(_ title: String, icon: String, selected: Bool = false) -> some View {
        Button { if !selected { notice = title } } label: {
            VStack(spacing: 0) {
                artwork(icon, template: true).frame(width: 32, height: 32)
                Text(title).font(.system(size: 10, weight: .medium)).tracking(-0.24).frame(height: 12)
            }
            .padding(.top, 2)
            .padding(.bottom, 4)
            .foregroundStyle(selected ? accent : secondary)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func artwork(_ name: String, template: Bool = false) -> some View {
        Image("PhoneTransferCalculator-TransferHome-" + name)
            .renderingMode(template ? .template : .original)
            .accessibilityHidden(true)
    }
}

private struct TransferHomeCardSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.white, in: .rect(cornerRadius: 24))
            .shadow(color: .black.opacity(0.12), radius: 17, y: 6)
    }
}

#Preview {
    NavigationStack { PhoneTransferCalculatorHomeView() }
}
