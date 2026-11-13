import SwiftUI

enum PhoneTransferMVPFlow: String, Identifiable {
    case phoneTransfer
    case topUp
    case betweenAccounts

    var id: String { rawValue }
}

enum PhoneTransferMVPData {
    static let blackAccountBalance = "15 568 ₽"
}

struct PhoneTransferMVPView: View {
    var flow: PhoneTransferMVPFlow = .phoneTransfer

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rawDigits = ""
    @State private var settledAmountDigits = ""
    @State private var isAmountFocused = true
    @State private var message = ""
    @State private var showsMessage = false
    @State private var showsPostcards = false
    @State private var selectedPostcard: String?
    @State private var postcardEntranceProgress: CGFloat = 1
    @State private var showsPostcardRemoveButton = false
    @State private var postcardRemovalProgress: CGFloat = 0
    @State private var postcardLayoutRelease: CGFloat = 0
    @State private var postcardGiftReturnProgress: CGFloat = 1
    @State private var showsAttachedPostcardPreview = false
    @State private var notice: String?
    @State private var isPaymentMenuPresented = false
    @State private var pendingPaymentAmount: String?
    @State private var transferChipEntrances = [CGFloat](repeating: 0, count: 3)
    @State private var transferChipOpacities = [Double](repeating: 0, count: 3)
    @State private var showsTransferInstallmentChip = false
    @State private var transferAmountQualifiesForInstallment = false
    @State private var installmentAppearanceTask: Task<Void, Never>?
    @State private var topUpChipEntrances = [CGFloat](repeating: 0, count: 3)
    @State private var topUpChipOpacities = [Double](repeating: 0, count: 3)
    @State private var topUpChipAnimationStarted = false
    @State private var topUpChipCollapseProgress: CGFloat = 0
    @State private var topUpChipDisappearanceProgress: CGFloat = 0
    @State private var topUpChipFadeProgress: CGFloat = 0
    @State private var topUpChipBlurProgress: CGFloat = 0
    @State private var topUpChipExitProgress: CGFloat = 0
    @State private var topUpChipLabelOpacity: Double = 1
    @State private var topUpChipCollapseID = 0
    @State private var amountSettleTask: Task<Void, Never>?

    private var showsAmountSuggestions: Bool {
        flow == .topUp || flow == .betweenAccounts
    }

    private var amountSuggestionCount: Int {
        flow == .topUp ? 3 : (flow == .betweenAccounts ? 2 : 0)
    }

    var body: some View {
        GeometryReader { geometry in
            // Figma's 375 × 812 frame reserves 44pt for the system status bar.
            // The amount section fills remaining space; the card, CTA and keypad hug below it.
            let focusedAmountHeight = max(140, geometry.size.height - geometry.safeAreaInsets.top - 594)
            let unfocusedAmountHeight = max(0, geometry.size.height - geometry.safeAreaInsets.top - 70 - 264)
            let amountAreaHeight = isAmountFocused ? focusedAmountHeight : unfocusedAmountHeight
            // The amount section is top-aligned so each control can animate its own
            // position. Center its 135pt content block in either layout state.
            let centeredContentOffset = max(0, (amountAreaHeight - 135) / 2)
            let postcardContentOffset = max(0, (focusedAmountHeight - 135) / 2)
            let amountContentOffset = selectedPostcard == nil
                ? centeredContentOffset
                : postcardContentOffset + (centeredContentOffset - postcardContentOffset) * postcardLayoutRelease

            VStack(spacing: 0) {
                    HStack {
                        Button(role: .cancel, action: { dismiss() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 20, weight: .medium))
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                        .controlSize(.regular)
                        .frame(width: 44, height: 44)
                        .accessibilityLabel("Закрыть")
                        Spacer()
                        if flow == .topUp {
                            PhoneTransferMVPTopUpMoreMenu()
                                .frame(width: 44, height: 44)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 10)
                    // Keep the app bar below the system status bar, as in Figma's 114pt navbar.
                    .padding(.top, geometry.safeAreaInsets.top)

                    amountAndAccessories(contentOffset: amountContentOffset)
                        .allowsHitTesting(postcardRemovalProgress == 0)
                        .frame(height: amountAreaHeight, alignment: .top)
                        .overlay {
                            if let selectedPostcard {
                                attachedPostcard(selectedPostcard, width: geometry.size.width, expandedTop: focusedAmountHeight, contentOffset: amountContentOffset)
                            }
                        }
                        .background {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture { setAmountFocused(false) }
                        }
                        .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.9), value: amountAreaHeight)

                    transferCard.padding(.bottom, 16)
                    transferAction.frame(height: 96, alignment: .top)
                    if isAmountFocused {
                        NumericKeyboard(
                            foreground: TransferStyle.text,
                            deleteImage: Image("PhoneTransferMVP-delete"),
                            onNumber: appendDigit,
                            onDelete: deleteDigit
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
            }
            .overlay {
                if showsAttachedPostcardPreview, let selectedPostcard {
                    attachedPostcardPreview(selectedPostcard, size: geometry.size, topInset: geometry.safeAreaInsets.top)
                        .transition(.opacity)
                        .zIndex(2)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: max(0, geometry.size.height), alignment: .top)
            .background {
                Color.white
                    .contentShape(Rectangle())
                    .onTapGesture { setAmountFocused(false) }
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .clipShape(.rect(topLeadingRadius: 38, topTrailingRadius: 38))
        .foregroundStyle(TransferStyle.text)
        .toolbar(.hidden, for: .navigationBar)
        .background {
            VStack(spacing: 0) {
                Color(red: 0.82, green: 0.82, blue: 0.83).frame(height: 120)
                Color.white
            }.ignoresSafeArea()
        }
        .preferredColorScheme(.light)
        .onDisappear {
            topUpChipCollapseID += 1
            amountSettleTask?.cancel()
            installmentAppearanceTask?.cancel()
            pendingPaymentAmount = nil
        }
        .task(id: reduceMotion) {
            if showsAmountSuggestions {
                guard !topUpChipAnimationStarted else { return }
                topUpChipAnimationStarted = true
                await animateTopUpSuggestionsIn(reset: false)
                return
            }

            guard flow == .phoneTransfer else { return }
            await animateTransferChipsIn()
        }
        .sheet(isPresented: $showsPostcards, onDismiss: animateSelectedPostcardEntrance) {
            PhoneTransferMVPPostcardPickerView { asset in
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    selectedPostcard = asset
                    postcardLayoutRelease = 0
                    postcardRemovalProgress = 0
                    postcardGiftReturnProgress = 1
                    postcardEntranceProgress = 0
                    showsPostcardRemoveButton = false
                }
            }
        }
        .sheet(isPresented: $showsMessage) {
            NavigationStack {
                Form { TextField("Сообщение получателю", text: $message, axis: .vertical) }
                    .navigationTitle("Сообщение")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово") { showsMessage = false } } }
            }
            .presentationDetents([.medium])
        }
        .alert("Перевод", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("Понятно", role: .cancel) { notice = nil }
        } message: { Text(notice ?? "") }
    }

    private func amountAndAccessories(contentOffset: CGFloat) -> some View {
        VStack(spacing: 16) {
            Button { setAmountFocused(true) } label: {
                AnimatedAmountView(rawDigits: rawDigits, showsCursor: isAmountFocused)
            }
            .buttonStyle(.plain)
                .frame(height: 57)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, 16)
                // AnimatedAmountView owns the cursor; offset the complete input
                // control so its text and caret share one moving coordinate space.
                .offset(y: contentOffset)
                .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.9), value: contentOffset)
                .accessibilityIdentifier("transfer-amount")
            accessories
                .offset(y: contentOffset)
                .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.9), value: contentOffset)
        }
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private var accessories: some View {
        if showsAmountSuggestions {
            amountSuggestions
        } else {
            transferAccessories
        }
    }

    private var amountSuggestions: some View {
        Group {
            if flow == .betweenAccounts {
                HStack(spacing: 8) {
                    PhoneTransferMVPPaymentSelectionPopover(isPresented: $isPaymentMenuPresented, onDismiss: selectPendingPayment) {
                        suggestionChip(digits: "", index: 0, width: 168, horizontalPadding: 10) {
                            HStack(spacing: 0) {
                                Text("Выбрать платеж")
                                    .padding(.horizontal, 4)
                                Image("PhoneTransferMVP-chip-triangle-down")
                                    .frame(width: 16, height: 16)
                                    .accessibilityHidden(true)
                            }
                            .font(.system(size: 15, weight: .semibold))
                        } action: {
                            isPaymentMenuPresented = true
                        }
                    } menu: {
                        paymentSelectionMenu
                    }
                    .frame(width: 168, height: 38)
                    suggestionChip(digits: "15568", index: 1, width: 175) {
                        Text("Вся сумма 15 568 ₽")
                            .font(.system(size: 15, weight: .semibold))
                    }
                }
                .padding(.leading, 16)
                .padding(.trailing, 8)
                .frame(maxWidth: .infinity, alignment: .center)
            } else {
                HStack(spacing: 8) {
                    amountSuggestion("23 876 ₽", digits: "23876", index: 0, width: 92)
                    amountSuggestion("10 000 ₽", digits: "10000", index: 1, width: 92)
                    amountSuggestion("5 000 ₽", digits: "5000", index: 2, width: 84)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 38)
    }

    private var paymentSelectionMenu: some View {
        VStack(spacing: 0) {
            paymentMenuItem("Минимальный платеж 4 620,12 ₽", amount: "4620")
            paymentMenuItem("По выписке 8 949,84 ₽", amount: "8949")
            paymentMenuItem("Весь долг 43 298,84 ₽", amount: "43298")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(width: 343, height: 140, alignment: .top)
    }

    private func paymentMenuItem(_ title: String, amount: String) -> some View {
        Button {
            // Let the native menu land before collapsing its source chip.
            pendingPaymentAmount = amount
            isPaymentMenuPresented = false
        } label: {
            Text(title)
                .font(.system(size: 17, weight: .regular))
                .tracking(-0.41)
                .foregroundStyle(TransferStyle.text)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 6)
                .padding(.trailing, 8)
                .frame(height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("payment-option-\(amount)")
    }

    private func selectPendingPayment() {
        guard let amount = pendingPaymentAmount else { return }
        pendingPaymentAmount = nil
        selectAmountSuggestion(amount)
    }

    private func amountSuggestion(_ title: String, digits: String, index: Int, width: CGFloat) -> some View {
        suggestionChip(digits: digits, index: index, width: width) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
        }
    }

    private func suggestionChip<Label: View>(
        digits: String,
        index: Int,
        width: CGFloat,
        horizontalPadding: CGFloat = 14,
        @ViewBuilder label: () -> Label,
        action: (() -> Void)? = nil
    ) -> some View {
        let collapse = topUpChipCollapseProgress
        let reveal = topUpChipOpacities[index]
        let circleScale = 1 - topUpChipDisappearanceProgress
        let exitScale = 1 - 0.1 * topUpChipExitProgress
        let chipOpacity = 1 - topUpChipFadeProgress
        let chipWidth = width + (38 - width) * collapse

        return Button {
            if let action {
                action()
            } else {
                selectAmountSuggestion(digits)
            }
        } label: {
            ZStack {
                Capsule()
                    .fill(TransferStyle.neutral)
                    .frame(width: chipWidth, height: 38)
                    .scaleEffect(circleScale * exitScale)
                    .opacity(reveal * Double(chipOpacity))

                label()
                    .lineLimit(1)
                    .minimumScaleFactor(flow == .betweenAccounts ? 0.8 : 1)
                    .padding(.horizontal, horizontalPadding)
                    .frame(width: width, height: 38)
                    .opacity(reveal * topUpChipLabelOpacity)
            }
            .frame(width: width, height: 38)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .frame(width: width, height: 38)
        .offset(x: collapseOffset(for: index), y: 20 * (1 - topUpChipEntrances[index]))
        .blur(radius: 8 * (1 - reveal) + 20 * max(topUpChipBlurProgress, topUpChipExitProgress))
        .allowsHitTesting(topUpChipEntrances[index] == 1 && topUpChipCollapseProgress == 0 && topUpChipLabelOpacity == 1)
    }

    private func selectAmountSuggestion(_ digits: String) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8)) {
            rawDigits = digits
        }
        collapseTopUpSuggestions()
        scheduleAmountDependentChanges(for: digits)
        setAmountFocused(true)
    }

    private func attachedPostcard(_ asset: String, width: CGFloat, expandedTop: CGFloat, contentOffset: CGFloat) -> some View {
        let wasCompact = isAmountFocused
        return Button {
            if wasCompact {
                setAmountFocused(false)
            } else {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.28)) {
                    showsAttachedPostcardPreview = true
                }
            }
        } label: {
            let width = isAmountFocused ? 38.0 : 118.0
            let height = isAmountFocused ? 38.0 : 212.0
            let cornerRadius = isAmountFocused ? 12.0 : 24.0
            let progress = isAmountFocused ? 1 : postcardEntranceProgress
            let flipAngle = 180 * (1 - Double(progress))

            ZStack {
                postcardBack(width: width, height: height, cornerRadius: cornerRadius)
                    .rotation3DEffect(.degrees(flipAngle + 180), axis: (x: 0, y: 1, z: 0), perspective: 0.65)
                    .opacity(progress < 0.5 ? 1 : 0)

                Image(asset)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
                    .rotation3DEffect(.degrees(flipAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.65)
                    .opacity(progress < 0.5 ? 0 : 1)
            }
            .frame(width: width, height: height)
            .scaleEffect(isAmountFocused ? 1 : (0.7 + 0.3 * postcardEntranceProgress) * (1 - 0.3 * postcardRemovalProgress))
            .opacity((isAmountFocused ? 1 : min(1, postcardEntranceProgress * 2)) * (1 - postcardRemovalProgress))
            .shadow(color: .black.opacity(isAmountFocused ? 0 : 0.14 * postcardEntranceProgress * (1 - postcardRemovalProgress)), radius: 14 * postcardEntranceProgress, x: 0, y: 8 * postcardEntranceProgress)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Добавленная открытка")
        .overlay(alignment: .topTrailing) {
            Button {
                guard postcardRemovalProgress == 0 else { return }
                guard !reduceMotion else {
                    selectedPostcard = nil
                    showsPostcardRemoveButton = false
                    return
                }
                withAnimation(.easeInOut(duration: 0.32), completionCriteria: .removed) {
                    postcardRemovalProgress = 1
                } completion: {
                    // Keep the existing input and chip views mounted while they move.
                    // Clearing the selection here replaces the chip row before it can travel.
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.9), completionCriteria: .removed) {
                        postcardLayoutRelease = 1
                    } completion: {
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            selectedPostcard = nil
                            showsPostcardRemoveButton = false
                            postcardRemovalProgress = 0
                            postcardLayoutRelease = 0
                            postcardGiftReturnProgress = 0
                        }
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(20))
                            withAnimation(.easeOut(duration: 0.46)) {
                                postcardGiftReturnProgress = 1
                            }
                        }
                    }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(red: 146 / 255, green: 153 / 255, blue: 162 / 255))
                    .frame(width: 30, height: 30)
                    .background(TransferStyle.card, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Удалить открытку")
            .offset(x: 9, y: -9)
            .opacity(isAmountFocused || !showsPostcardRemoveButton ? 0 : 1 - postcardRemovalProgress)
            .allowsHitTesting(!isAmountFocused && showsPostcardRemoveButton && postcardRemovalProgress == 0)
            .accessibilityHidden(isAmountFocused || !showsPostcardRemoveButton || postcardRemovalProgress > 0)
        }
        .position(
            x: isAmountFocused ? (showsTransferInstallmentChip ? 40 : width / 2 - 62) : width / 2,
            y: isAmountFocused ? contentOffset + 92 : expandedTop + 106
        )
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: showsTransferInstallmentChip)
    }

    private func animateSelectedPostcardEntrance() {
        guard selectedPostcard != nil else { return }
        guard !reduceMotion else {
            postcardEntranceProgress = 1
            showsPostcardRemoveButton = true
            return
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(90))
            withAnimation(.spring(response: 0.72, dampingFraction: 0.56)) {
                postcardEntranceProgress = 1
            }
            try? await Task.sleep(for: .milliseconds(400))
            guard selectedPostcard != nil, postcardRemovalProgress == 0 else { return }
            withAnimation(.easeOut(duration: 0.18)) {
                showsPostcardRemoveButton = true
            }
        }
    }

    private func postcardBack(width: CGFloat, height: CGFloat, cornerRadius: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Color(red: 0.96, green: 0.95, blue: 0.98))
            RoundedRectangle(cornerRadius: max(8, cornerRadius - 10))
                .stroke(.white.opacity(0.72), lineWidth: 1)
                .padding(9)
            Image(systemName: "gift.fill")
                .font(.system(size: min(width, height) * 0.22, weight: .regular))
                .foregroundStyle(Color(red: 0.76, green: 0.55, blue: 0.87).opacity(0.85))
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }

    private func attachedPostcardPreview(_ asset: String, size: CGSize, topInset: CGFloat) -> some View {
        let cardWidth = min(size.width - 64, (size.height - topInset - 100) * 311 / 552)
        return ZStack {
            Color.white.opacity(0.84)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { closeAttachedPostcardPreview() }

            Image(asset)
                .resizable()
                .scaledToFill()
                .frame(width: cardWidth, height: cardWidth * 552 / 311)
                .clipShape(RoundedRectangle(cornerRadius: 42))
                .scaleEffect(reduceMotion ? 1 : (showsAttachedPostcardPreview ? 1 : 0.7))
                .opacity(showsAttachedPostcardPreview ? 1 : 0)
                .position(x: size.width / 2, y: size.height / 2)
                .accessibilityLabel("Предпросмотр открытки")

            VStack {
                HStack {
                    Button {
                        closeAttachedPostcardPreview()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .medium))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.regular)
                    .frame(width: 44, height: 44)
                    .accessibilityLabel("Закрыть предпросмотр")
                    Spacer()
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, topInset + 16)
        }
        .frame(width: size.width, height: size.height)
        .background(.ultraThinMaterial)
        .ignoresSafeArea(edges: .bottom)
    }

    private func closeAttachedPostcardPreview() {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            showsAttachedPostcardPreview = false
        }
    }

    private var transferAccessories: some View {
        GeometryReader { geometry in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button { setAmountFocused(false); showsPostcards = true } label: {
                        Image(selectedPostcard ?? "PhoneTransferMVP-gifts")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 46)
                    }
                    .accessibilityLabel("Подарок")
                    .frame(width: 48, height: 38)
                    .opacity(selectedPostcard == nil ? postcardGiftReturnProgress : 0)
                    .blur(radius: 8 * (1 - postcardGiftReturnProgress))
                    .allowsHitTesting(selectedPostcard == nil)
                    .accessibilityHidden(selectedPostcard != nil)
                    .transferChipEntrance(index: 0, entrances: transferChipEntrances, opacities: transferChipOpacities)

                    Button { setAmountFocused(false); showsMessage = true } label: {
                        Text(message.isEmpty ? "Сообщение" : message)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1)
                            .frame(width: 116, height: 38)
                            .background(TransferStyle.neutral, in: Capsule())
                    }
                    .frame(width: 116, height: 38)
                    .transferChipEntrance(index: 1, entrances: transferChipEntrances, opacities: transferChipOpacities)

                    if showsTransferInstallmentChip {
                        Button {
                            setAmountFocused(false)
                            notice = "Оплата в рассрочку появится в отдельном эксперименте."
                        } label: {
                            Text("Рассрочка по кредитке")
                                .font(.system(size: 15, weight: .semibold))
                                .lineLimit(1)
                                .frame(width: 203, height: 38)
                                .background(TransferStyle.neutral, in: Capsule())
                        }
                        .accessibilityIdentifier("transfer-installment")
                        .frame(width: 203, height: 38)
                        .transferChipEntrance(index: 2, entrances: transferChipEntrances, opacities: transferChipOpacities)
                    }
                }
                .padding(.horizontal, 16)
                .frame(minWidth: geometry.size.width)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .scrollClipDisabled()
        }
        .buttonStyle(.plain)
        .frame(height: 38)
        .accessibilityIdentifier("transfer-chip-row")
    }

    private var transferCard: some View {
        VStack(spacing: 0) {
            if flow == .topUp {
                transferRow(title: "23 876 ₽", subtitle: "с Альфа-Карта", account: false)
            } else if flow == .betweenAccounts {
                transferRow(title: "15 568 ₽", subtitle: "с Black", account: true, selectionNotice: "Выбран счёт списания: Black.")
            } else {
                transferRow(title: PhoneTransferMVPData.blackAccountBalance, subtitle: "с Black", account: true)
            }
            HStack {
                Image("PhoneTransferMVP-arrow").resizable().frame(width: 16, height: 16)
                    .accessibilityHidden(true)
                Spacer()
            }.padding(.leading, 28)
            if flow == .topUp {
                transferRow(title: PhoneTransferMVPData.blackAccountBalance, subtitle: "на Black", account: true)
            } else if flow == .betweenAccounts {
                transferRow(title: "1 450 ₽", subtitle: "на Платинум", account: true, selectionNotice: "Выбран счёт зачисления: Платинум.")
            } else {
                transferRow(title: "Игорь Б.", subtitle: "+7 921 999-88-77", account: false)
            }
        }
        .padding(.vertical, 12)
        .background(TransferStyle.card, in: .rect(cornerRadius: 24))
        .padding(.horizontal, 16)
        .onTapGesture { setAmountFocused(false) }
    }

    private func transferRow(title: String, subtitle: String, account: Bool, selectionNotice: String? = nil) -> some View {
        Button { setAmountFocused(false); notice = selectionNotice ?? (account ? "Счёт для перевода: Black. Доступно \(PhoneTransferMVPData.blackAccountBalance)." : "Получатель: Игорь Б., +7 921 999-88-77.") } label: {
            HStack(spacing: 16) {
                Group {
                    if account {
                        Image("PhoneTransferMVP-account").resizable()
                            .frame(width: 40, height: 40)
                    } else {
                        Image("PhoneTransferMVP-bank").resizable().scaledToFill()
                            .frame(width: 40, height: 40).clipShape(.circle)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 17, weight: .bold))
                    Text(subtitle).font(.system(size: 15))
                }
                Spacer(minLength: 0)
                Image("PhoneTransferMVP-down").renderingMode(.template).resizable().frame(width: 16, height: 16).foregroundStyle(Color(red: 0, green: 16/255, blue: 36/255).opacity(0.22))
            }
            .padding(.horizontal, 16).frame(height: 56)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private var transferActionTitle: String {
        guard !isZeroAmount(settledAmountDigits) else { return "Перевести" }
        let amount = String(AmountFormatter().renderItems(fromRawDigits: settledAmountDigits).map(\.char))
        return "Перевести \(amount) ₽"
    }

    private var transferAction: some View {
        VStack(spacing: 16) {
            Button {
                setAmountFocused(false)
                notice = rawDigits.allSatisfy({ $0 == "0" }) ? "Введите сумму перевода." : "Демонстрация: перевод подготовлен. Деньги не отправлены."
            } label: {
                Text(transferActionTitle).font(.system(size: 17))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity).frame(height: 56)
                    .background(TransferStyle.yellow, in: .rect(cornerRadius: 16))
            }.buttonStyle(.plain)
            Button { setAmountFocused(false); notice = "В этом примере комиссия за перевод — 0 ₽." } label: {
                HStack(spacing: 6) {
                    Text("Без комиссии").font(.system(size: 13))
                    Image("PhoneTransferMVP-right").renderingMode(.template).resizable().frame(width: 5.25, height: 12)
                }.foregroundStyle(TransferStyle.secondary)
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 16).padding(.bottom, 8)
    }

    private func appendDigit(_ digit: Int) {
        guard isAmountFocused else { return }
        guard rawDigits.count < 12 else { return }
        let updatedDigits = rawDigits + String(digit)
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7)) {
            rawDigits = updatedDigits
        }
        scheduleAmountDependentChanges(for: updatedDigits)
    }

    private func collapseTopUpSuggestions() {
        guard showsAmountSuggestions, topUpChipCollapseProgress == 0, topUpChipLabelOpacity == 1 else { return }
        topUpChipCollapseID += 1
        let collapseID = topUpChipCollapseID
        guard !reduceMotion else {
            topUpChipLabelOpacity = 0
            topUpChipCollapseProgress = 1
            topUpChipDisappearanceProgress = 1
            topUpChipFadeProgress = 1
            topUpChipBlurProgress = 1
            topUpChipExitProgress = 1
            return
        }

        // Begin narrowing as labels fade. Blur and scale echo the amount
        // digits' deletion transition after the labels are gone.
        withAnimation(.easeOut(duration: 0.12), completionCriteria: .removed) {
            topUpChipLabelOpacity = 0
        } completion: {
            guard topUpChipCollapseID == collapseID, topUpChipLabelOpacity == 0 else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72).delay(0.20)) {
                topUpChipDisappearanceProgress = 1
            }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72).delay(0.20)) {
                topUpChipExitProgress = 1
            }
        }
        withAnimation(.easeInOut(duration: 0.28)) {
            topUpChipCollapseProgress = 1
        }
        withAnimation(.easeInOut(duration: 0.48)) {
            topUpChipBlurProgress = 1
        }
        withAnimation(.easeInOut(duration: 0.48).delay(0.10)) {
            topUpChipFadeProgress = 1
        }
    }

    private func isZeroAmount(_ digits: String) -> Bool {
        digits.isEmpty || digits.allSatisfy { $0 == "0" }
    }

    private func showTopUpSuggestionsIfNeeded() {
        guard showsAmountSuggestions, topUpChipCollapseProgress > 0 || topUpChipLabelOpacity < 1 else { return }
        // Invalidates a pending fade completion if the amount is cleared quickly.
        topUpChipCollapseID += 1

        // Reset the morph while the chips are transparent, then replay their rise.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            topUpChipCollapseProgress = 0
            topUpChipDisappearanceProgress = 0
            topUpChipFadeProgress = 0
            topUpChipBlurProgress = 0
            topUpChipExitProgress = 0
            topUpChipLabelOpacity = 1
            topUpChipEntrances = [0, 0, 0]
            topUpChipOpacities = [0, 0, 0]
        }
        Task { await animateTopUpSuggestionsIn(reset: false) }
    }

    @MainActor
    private func animateTopUpSuggestionsIn(reset: Bool) async {
        if reset {
            topUpChipCollapseID += 1
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                topUpChipCollapseProgress = 0
                topUpChipDisappearanceProgress = 0
                topUpChipFadeProgress = 0
                topUpChipBlurProgress = 0
                topUpChipExitProgress = 0
                topUpChipLabelOpacity = 1
                topUpChipEntrances = [0, 0, 0]
                topUpChipOpacities = [0, 0, 0]
            }
        }

        guard !reduceMotion else {
            topUpChipEntrances = [1, 1, 1]
            topUpChipOpacities = [1, 1, 1]
            return
        }

        do { try await Task.sleep(for: .milliseconds(300)) }
        catch { return }
        guard topUpChipCollapseProgress == 0, topUpChipLabelOpacity == 1 else { return }

        for index in 0..<amountSuggestionCount {
            guard topUpChipCollapseProgress == 0, topUpChipLabelOpacity == 1 else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                topUpChipOpacities[index] = 1
            }
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                topUpChipEntrances[index] = 1
            }
            if index < amountSuggestionCount - 1 {
                do { try await Task.sleep(for: .milliseconds(80)) }
                catch { return }
            }
        }
    }

    private func collapseOffset(for index: Int) -> CGFloat {
        let widths: [CGFloat] = flow == .betweenAccounts ? [168, 175] : [92, 92, 84]
        let gap: CGFloat = 8
        let rowWidth = widths.reduce(0, +) + CGFloat(widths.count - 1) * gap
        let leading = widths.prefix(index).reduce(0, +) + CGFloat(index) * gap
        // The account row has 16pt leading / 8pt trailing padding, placing its
        // content center 4pt right of the screen center.
        let paddingOffset: CGFloat = flow == .betweenAccounts ? 4 : 0
        let initialCenter = leading + widths[index] / 2 - rowWidth / 2 + paddingOffset
        // Narrow into 38pt circles spaced 8pt apart, then converge at the center.
        // This is identical to the original three-chip top-up trajectory.
        let circleCenter = (CGFloat(index) - CGFloat(widths.count - 1) / 2) * (38 + gap)
        return (circleCenter - initialCenter) * topUpChipCollapseProgress
            - circleCenter * topUpChipDisappearanceProgress
    }

    private func deleteDigit() {
        guard isAmountFocused else { return }
        guard !rawDigits.isEmpty else { return }
        var updatedDigits = rawDigits
        _ = updatedDigits.removeLast()
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7)) {
            rawDigits = updatedDigits
        }
        scheduleAmountDependentChanges(for: updatedDigits)
    }

    private func scheduleAmountDependentChanges(for digits: String) {
        amountSettleTask?.cancel()
        amountSettleTask = Task { @MainActor in
            do { try await Task.sleep(for: .milliseconds(500)) }
            catch { return }
            guard !Task.isCancelled, rawDigits == digits else { return }
            settledAmountDigits = digits
            if showsAmountSuggestions {
                if isZeroAmount(digits) { showTopUpSuggestionsIfNeeded() }
                else { collapseTopUpSuggestions() }
            } else {
                updateTransferInstallmentSuggestion(for: digits)
            }
        }
    }

    @MainActor
    private func animateTransferChipsIn() async {
        guard !reduceMotion else {
            transferChipEntrances[0] = 1
            transferChipEntrances[1] = 1
            transferChipOpacities[0] = 1
            transferChipOpacities[1] = 1
            return
        }

        do { try await Task.sleep(for: .milliseconds(300)) }
        catch { return }
        for index in 0..<2 {
            withAnimation(.easeOut(duration: 0.22)) {
                transferChipOpacities[index] = 1
            }
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                transferChipEntrances[index] = 1
            }
            if index == 0 {
                do { try await Task.sleep(for: .milliseconds(80)) }
                catch { return }
            }
        }
    }

    private func updateTransferInstallmentSuggestion(for digits: String) {
        guard flow == .phoneTransfer else { return }
        let qualifies = (Int(digits) ?? 0) >= 500
        guard qualifies != transferAmountQualifiesForInstallment else { return }
        transferAmountQualifiesForInstallment = qualifies
        installmentAppearanceTask?.cancel()

        if qualifies {
            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8)) {
                showsTransferInstallmentChip = true
            }
            transferChipEntrances[2] = 0
            transferChipOpacities[2] = 0
            installmentAppearanceTask = Task { @MainActor in
                if !reduceMotion {
                    do { try await Task.sleep(for: .milliseconds(20)) }
                    catch { return }
                }
                guard transferAmountQualifiesForInstallment else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                    transferChipOpacities[2] = 1
                }
                withAnimation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.2)) {
                    transferChipEntrances[2] = 1
                }
            }
        } else {
            guard !reduceMotion else {
                showsTransferInstallmentChip = false
                transferChipEntrances[2] = 0
                transferChipOpacities[2] = 0
                return
            }
            withAnimation(.easeOut(duration: 0.22)) {
                transferChipOpacities[2] = 0
            }
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                transferChipEntrances[2] = 0
            }
            installmentAppearanceTask = Task { @MainActor in
                do { try await Task.sleep(for: .milliseconds(350)) }
                catch { return }
                guard !transferAmountQualifiesForInstallment else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    showsTransferInstallmentChip = false
                }
            }
        }
    }

    private func setAmountFocused(_ focused: Bool) {
        guard isAmountFocused != focused else { return }
        withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.9)) {
            isAmountFocused = focused
        }
    }
}

private extension View {
    func transferChipEntrance(index: Int, entrances: [CGFloat], opacities: [Double]) -> some View {
        self
            .offset(y: 20 * (1 - entrances[index]))
            .blur(radius: 8 * (1 - opacities[index]))
            .opacity(opacities[index])
            .allowsHitTesting(entrances[index] == 1 && opacities[index] == 1)
            .accessibilityHidden(entrances[index] < 1 || opacities[index] < 1)
    }
}

private enum TransferStyle {
    static let text = Color("PhoneTransferMVP-text-primary")
    static let secondary = Color("PhoneTransferMVP-text-secondary")
    static let neutral = Color("PhoneTransferMVP-background-neutral-1")
    static let card = Color("PhoneTransferMVP-background-neutral-1-on-base")
    static let blue = Color("PhoneTransferMVP-background-accent-2")
    static let yellow = Color("PhoneTransferMVP-background-accent-1")
}

#Preview { NavigationStack { PhoneTransferMVPView() } }
