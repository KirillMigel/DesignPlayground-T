import SwiftUI

enum PhoneTransferCalculatorFlow: String, Identifiable {
    case phoneTransfer
    case topUp
    case betweenAccounts

    var id: String { rawValue }
}

enum PhoneTransferCalculatorData {
    static let blackAccountBalance = "15 568 ₽"
}

struct PhoneTransferCalculatorView: View {
    var flow: PhoneTransferCalculatorFlow = .phoneTransfer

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
    @State private var chipProgress: CGFloat = 0
    @State private var plusEntrance: CGFloat = 0
    @State private var plusOpacity: Double = 0
    @State private var transferGiftIsCollapsed = false
    @State private var transferInstallmentProgress: CGFloat = 0
    @State private var transferInstallmentExitProgress: CGFloat = 0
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
                            PhoneTransferCalculatorTopUpMoreMenu()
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
                            foreground: PhoneTransferCalculatorStyle.text,
                            deleteImage: Image("PhoneTransferCalculator-PhoneTransfer-delete"),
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
        .foregroundStyle(PhoneTransferCalculatorStyle.text)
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
            if reduceMotion {
                plusEntrance = 1
                plusOpacity = 1
                chipProgress = 1
                return
            }
            guard chipProgress == 0 else { return }
            // Present the centered plus first, then separate the chips after its rise.
            do { try await Task.sleep(for: .milliseconds(450)) }
            catch { return }
            withAnimation(.easeOut(duration: 0.22)) { plusOpacity = 1 }
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) { plusEntrance = 1 }
            do { try await Task.sleep(for: .milliseconds(380)) }
            catch { return }
            withAnimation(.easeInOut(duration: 0.7), completionCriteria: .removed) {
                chipProgress = 1
            } completion: {
                animateTransferGiftCollapse()
            }
        }
        .sheet(isPresented: $showsPostcards, onDismiss: animateSelectedPostcardEntrance) {
            PhoneTransferCalculatorPostcardPickerView { asset in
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
        } else if selectedPostcard != nil {
            attachedPostcardAccessories
        } else {
            transferAccessories
        }
    }

    private var amountSuggestions: some View {
        Group {
            if flow == .betweenAccounts {
                HStack(spacing: 8) {
                    PhoneTransferCalculatorPaymentSelectionPopover(isPresented: $isPaymentMenuPresented, onDismiss: selectPendingPayment) {
                        suggestionChip(digits: "", index: 0, width: 168, horizontalPadding: 10) {
                            HStack(spacing: 0) {
                                Text("Выбрать платеж")
                                    .padding(.horizontal, 4)
                                Image("PhoneTransferCalculator-PhoneTransfer-chip-triangle-down")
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
                .foregroundStyle(PhoneTransferCalculatorStyle.text)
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
                    .fill(PhoneTransferCalculatorStyle.neutral)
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

    // Reserve the thumbnail slot while one postcard view moves between both layouts.
    private var attachedPostcardAccessories: some View {
        HStack(spacing: 12) {
            PhoneTransferCalculatorAccessoriesMenu(
                addPostcard: { setAmountFocused(false); showsPostcards = true },
                addMessage: { setAmountFocused(false); showsMessage = true },
                payInInstallments: { setAmountFocused(false); notice = "Оплата в рассрочку появится в отдельном эксперименте." },
                addLoanAgreement: { setAmountFocused(false); notice = "Договор займа появится в отдельном эксперименте." }
            )
            .frame(width: 38, height: 38)
            Button { setAmountFocused(false); showsMessage = true } label: {
                Text(message.isEmpty ? "Сообщение" : message)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                    .frame(width: 116, height: 38)
                    .background(PhoneTransferCalculatorStyle.neutral, in: Capsule())
            }
            if isAmountFocused {
                Color.clear.frame(width: 38, height: 38)
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(height: 38)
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
                    .background(PhoneTransferCalculatorStyle.card, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Удалить открытку")
            .offset(x: 9, y: -9)
            .opacity(isAmountFocused || !showsPostcardRemoveButton ? 0 : 1 - postcardRemovalProgress)
            .allowsHitTesting(!isAmountFocused && showsPostcardRemoveButton && postcardRemovalProgress == 0)
            .accessibilityHidden(isAmountFocused || !showsPostcardRemoveButton || postcardRemovalProgress > 0)
        }
        .position(
            x: width / 2 + (isAmountFocused ? 89 : 0),
            y: isAmountFocused ? contentOffset + 92 : expandedTop + 106
        )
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
        PhoneTransferCalculatorChipEntrance(progress: chipProgress, installmentProgress: transferInstallmentProgress, installmentExitProgress: transferInstallmentExitProgress, giftReturnProgress: postcardGiftReturnProgress, plus: {
            PhoneTransferCalculatorAccessoriesMenu(
                addPostcard: { setAmountFocused(false); showsPostcards = true },
                addMessage: { setAmountFocused(false); showsMessage = true },
                payInInstallments: { setAmountFocused(false); notice = "Оплата в рассрочку появится в отдельном эксперименте." },
                addLoanAgreement: { setAmountFocused(false); notice = "Договор займа появится в отдельном эксперименте." }
            )
            .frame(width: 38, height: 38)
        }, message: {
            Button { setAmountFocused(false); showsMessage = true } label: {
                Text(message.isEmpty ? "Сообщение" : message)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                    .frame(width: 116, height: 38)
                    .contentShape(Capsule())
            }
        }, gift: {
            Button { setAmountFocused(false); showsPostcards = true } label: {
                Image(selectedPostcard ?? "PhoneTransferCalculator-PhoneTransfer-gifts").resizable().scaledToFit().frame(width: 48, height: 46)
            }
            .accessibilityLabel("Подарок")
            .accessibilityHidden(transferGiftIsCollapsed)
        }, installment: {
            Button { setAmountFocused(false); notice = "Оплата в рассрочку появится в отдельном эксперименте." } label: {
                Text("Рассрочка по кредитке")
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(width: 203, height: 38)
                    .contentShape(Capsule())
            }
            .accessibilityIdentifier("transfer-installment")
            .accessibilityHidden(!transferGiftIsCollapsed)
        })
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(height: 38)
        // At progress zero the two silhouettes overlap into one centered circle.
        .offset(y: 20 * (1 - plusEntrance))
        // Match the amount digits' 8pt blur, clearing it during the fade-in.
        .blur(radius: 8 * (1 - plusOpacity))
        // Finish the fade early so the spring's return never dims the button.
        .opacity(plusOpacity)
        .allowsHitTesting(plusEntrance == 1)
        .accessibilityHidden(plusEntrance < 1)
    }

    private var transferCard: some View {
        VStack(spacing: 0) {
            if flow == .topUp {
                transferRow(title: "23 876 ₽", subtitle: "с Альфа-Карта", account: false)
            } else if flow == .betweenAccounts {
                transferRow(title: "15 568 ₽", subtitle: "с Black", account: true, selectionNotice: "Выбран счёт списания: Black.")
            } else {
                transferRow(title: PhoneTransferCalculatorData.blackAccountBalance, subtitle: "с Black", account: true)
            }
            HStack {
                Image("PhoneTransferCalculator-PhoneTransfer-arrow").resizable().frame(width: 16, height: 16)
                    .accessibilityHidden(true)
                Spacer()
            }.padding(.leading, 28)
            if flow == .topUp {
                transferRow(title: PhoneTransferCalculatorData.blackAccountBalance, subtitle: "на Black", account: true)
            } else if flow == .betweenAccounts {
                transferRow(title: "1 450 ₽", subtitle: "на Платинум", account: true, selectionNotice: "Выбран счёт зачисления: Платинум.")
            } else {
                transferRow(title: "Игорь Б.", subtitle: "+7 921 999-88-77", account: false)
            }
        }
        .padding(.vertical, 12)
        .background(PhoneTransferCalculatorStyle.card, in: .rect(cornerRadius: 24))
        .padding(.horizontal, 16)
        .onTapGesture { setAmountFocused(false) }
    }

    private func transferRow(title: String, subtitle: String, account: Bool, selectionNotice: String? = nil) -> some View {
        Button { setAmountFocused(false); notice = selectionNotice ?? (account ? "Счёт для перевода: Black. Доступно \(PhoneTransferCalculatorData.blackAccountBalance)." : "Получатель: Игорь Б., +7 921 999-88-77.") } label: {
            HStack(spacing: 16) {
                Group {
                    if account {
                        Image("PhoneTransferCalculator-PhoneTransfer-account").resizable()
                            .frame(width: 40, height: 40)
                    } else {
                        Image("PhoneTransferCalculator-PhoneTransfer-bank").resizable().scaledToFill()
                            .frame(width: 40, height: 40).clipShape(.circle)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 17, weight: .bold))
                    Text(subtitle).font(.system(size: 15))
                }
                Spacer(minLength: 0)
                Image("PhoneTransferCalculator-PhoneTransfer-down").renderingMode(.template).resizable().frame(width: 16, height: 16).foregroundStyle(Color(red: 0, green: 16/255, blue: 36/255).opacity(0.22))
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
                    .background(PhoneTransferCalculatorStyle.yellow, in: .rect(cornerRadius: 16))
            }.buttonStyle(.plain)
            Button { setAmountFocused(false); notice = "В этом примере комиссия за перевод — 0 ₽." } label: {
                HStack(spacing: 6) {
                    Text("Без комиссии").font(.system(size: 13))
                    Image("PhoneTransferCalculator-PhoneTransfer-right").renderingMode(.template).resizable().frame(width: 5.25, height: 12)
                }.foregroundStyle(PhoneTransferCalculatorStyle.secondary)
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
                updateTransferGiftCollapse(for: digits)
            }
        }
    }

    private func updateTransferGiftCollapse(for digits: String) {
        guard flow == .phoneTransfer else { return }
        let shouldCollapse = (Int(digits) ?? 0) >= 500
        guard shouldCollapse != transferGiftIsCollapsed else { return }
        transferGiftIsCollapsed = shouldCollapse
        // Let the gift finish appearing before starting its collapse, even when
        // the user enters the threshold amount during the accessory entrance.
        guard chipProgress == 1 else { return }
        animateTransferGiftCollapse()
    }

    private func animateTransferGiftCollapse() {
        if transferGiftIsCollapsed {
            // The geometry supplies a continuous curve through the reference
            // silhouettes. A monotonic clock also keeps the late label fade stable.
            withAnimation(reduceMotion ? nil : .linear(duration: 0.5)) {
                transferInstallmentProgress = 1
                transferInstallmentExitProgress = 0
            }
        } else {
            guard transferInstallmentProgress > 0 else { return }
            // Keep the entry geometry in place while the chip shrinks and blurs
            // around its own centre. Do not play the bubble separation backwards.
            withAnimation(reduceMotion ? nil : .linear(duration: 0.5), completionCriteria: .removed) {
                transferInstallmentExitProgress = 1
            } completion: {
                guard !transferGiftIsCollapsed else { return }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    transferInstallmentProgress = 0
                    transferInstallmentExitProgress = 0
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

/// One coordinate system keeps the initial circle at the actual row midpoint.
private struct PhoneTransferCalculatorChipEntrance<Plus: View, Message: View, Gift: View, Installment: View>: View, Animatable {
    var progress: CGFloat
    var installmentProgress: CGFloat
    var installmentExitProgress: CGFloat
    var giftReturnProgress: CGFloat = 1
    @ViewBuilder var plus: () -> Plus
    @ViewBuilder var message: () -> Message
    @ViewBuilder var gift: () -> Gift
    @ViewBuilder var installment: () -> Installment

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(progress, installmentProgress), AnimatablePair(installmentExitProgress, giftReturnProgress)) }
        set {
            progress = newValue.first.first
            installmentProgress = newValue.first.second
            installmentExitProgress = newValue.second.first
            giftReturnProgress = newValue.second.second
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let center = geometry.size.width / 2
            // Keep the continuous slide, then overshoot and settle together.
            let movement = linearPhase(from: 0, to: 0.7)
            let bounce = settlingBounce(from: 0.7)
            let basePlusX = center - 95 * movement - 18 * bounce
            let baseMessageX = center - 6 * movement - 5 * bounce
            // Finish the bubble expansion first, then use the same single
            // horizontal overshoot as the row's opening animation.
            let installmentTime = min(max(installmentProgress, 0), 1)
            let installmentValue = min(installmentTime / 0.7, 1)
            let installmentBounce = settlingBounce(installmentTime, from: 0.7)
            // Grow the lobe into a full-width capsule while its elastic neck
            // stays attached. Height and cap radius never change.
            let entryWidth = interpolate(installmentValue, through: [
                (0, 38), (0.18, 38), (0.36, 66), (0.55, 109), (0.8, 168), (1, 203)
            ])
            let lobeOffset = interpolate(installmentValue, through: [
                (0, 0), (0.18, 30), (0.36, 38), (0.55, 48), (0.8, 48), (1, 50)
            ])
            let addedWidth = lobeOffset + entryWidth - 38
            // Centre the growing row (including the outgoing gift) until its
            // leading edge reaches the 16pt inset, then let it overflow right.
            let settledPlusX = max(35, basePlusX - addedWidth / 2)
            let entryPlusX = settledPlusX - 18 * installmentBounce
            let entryMessageX = baseMessageX + settledPlusX - basePlusX + addedWidth
                + 30 * installmentBounce
            let exitTime = min(max(installmentExitProgress, 0), 1)
            let exit = phase(exitTime, from: 0, to: 1)
            let layoutPresence = 1 - phase(exitTime, from: 0, to: 0.7)
            // Reuse the opening row's single overshoot in the return direction.
            // Only the remaining row moves; the disappearing chip stays centred.
            let exitBounce = settlingBounce(exitTime, from: 0.7)
            // The attached-card pair sits 31pt to the right. Start the
            // returning row there, then slide it left as the gift fades in.
            let postcardReturnShift = 31 * (1 - giftReturnProgress)
            let plusX = basePlusX + (entryPlusX - basePlusX) * layoutPresence
                + 8 * exitBounce + postcardReturnShift
            let messageX = baseMessageX + (entryMessageX - baseMessageX) * layoutPresence
                - 12 * exitBounce + postcardReturnShift
            let installmentX = settledPlusX - 19 + lobeOffset + entryWidth / 2
                + 24 * installmentBounce + postcardReturnShift
            let installmentWidth = entryWidth + (38 - entryWidth) * phase(exit, from: 0, to: 0.6)
            let installmentScale = 1 - phase(exit, from: 0.4, to: 1)
            let installmentFade = phase(exit, from: 0.18, to: 0.85)
            // Keep the bridge through the widening, then ease it away before
            // the horizontal overshoot begins at 0.7.
            let installmentNeck = interpolate(installmentTime, through: [
                (0, 38), (0.126, 29), (0.252, 21), (0.5, 18), (0.56, 16), (0.6, 10), (0.65, 0), (0.7, 0), (1, 0)
            ]) * (1 - exit)
            let pinch = phase(installmentTime, from: 0.53, to: 0.65)
            let installmentLabel = phase(installmentValue, from: 0.84, to: 1)
                * (1 - phase(exit, from: 0, to: 0.2))
            // One continuous curve avoids stopping at each storyboard frame.
            let widening = phase(from: 0.25, to: 0.7)
            let width = 38 + 78 * widening
            let reveal = phase(from: 0.7, to: 0.88)
            // The gift joins the final part of the widening, after separation.
            let giftReveal = phase(from: 0.5, to: 0.7)
            // Keep translation independent of the chip's changing width and scale.
            let expandedGiftX = center + 65 + 24 * linearPhase(from: 0.5, to: 0.7) + 12 * bounce
            // The outgoing gift remains identifiable at the round-lobe stage,
            // then disappears while the new capsule widens.
            let giftCollapse = installmentValue * (1 - exit)
            let giftFade = phase(giftCollapse, from: 0.05, to: 0.6)
            let giftX = expandedGiftX + messageX - baseMessageX
            let giftBlur = 14 * phase(giftCollapse, from: 0, to: 0.6)
            let neck = sample([0, 14, 10, 10, 0, 0, 0])

            // Preserve viewport-based animation coordinates while giving the
            // scroll view the full visible row width, plus its trailing inset.
            // A hidden gift must not leave empty space at the end of the row.
            let messageTrailingEdge = messageX + width / 2
            let giftTrailingEdge = giftReveal > 0 && giftFade < 1 ? giftX + 24 : 0
            let contentWidth = max(geometry.size.width, max(messageTrailingEdge, giftTrailingEdge) + 16)

            ScrollView(.horizontal, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    ZStack {
                        PhoneTransferCalculatorInstallmentBubble(
                            plusCenterX: plusX - (installmentX - installmentWidth / 2),
                            neckThickness: installmentNeck,
                            pinch: pinch
                        )
                        .fill(PhoneTransferCalculatorStyle.chipSurface)
                        .allowsHitTesting(false)
                        installment()
                            .opacity(installmentLabel)
                            .frame(width: installmentWidth, height: 38)
                            .clipShape(Capsule())
                            .accessibilityHidden(installmentLabel < 1)
                            .allowsHitTesting(installmentLabel >= 1)
                    }
                    .frame(width: installmentWidth, height: 38)
                    .scaleEffect(installmentScale)
                    .opacity(installmentValue > 0 ? 1 - installmentFade : 0)
                    .blur(radius: 20 * phase(exit, from: 0.08, to: 0.85))
                    .position(x: installmentX, y: 19)

                    // Keep a curved neck even as the message circle becomes a capsule.
                    // Drawing one silhouette preserves the exact 38pt height.
                    Canvas { context, _ in
                        var silhouette = Path(ellipseIn: CGRect(x: plusX - 19, y: 0, width: 38, height: 38))
                        silhouette.addRoundedRect(in: CGRect(x: messageX - width / 2, y: 0, width: width, height: 38), cornerSize: CGSize(width: 19, height: 19))
                        let left = plusX + 12
                        let right = messageX - width / 2 + 7
                        if neck > 0, right > left {
                            let middle = (left + right) / 2
                            silhouette.move(to: CGPoint(x: left, y: 4))
                            silhouette.addCurve(to: CGPoint(x: right, y: 4), control1: CGPoint(x: middle, y: 19 - neck), control2: CGPoint(x: middle, y: 19 - neck))
                            silhouette.addLine(to: CGPoint(x: right, y: 34))
                            silhouette.addCurve(to: CGPoint(x: left, y: 34), control1: CGPoint(x: middle, y: 19 + neck), control2: CGPoint(x: middle, y: 19 + neck))
                            silhouette.closeSubpath()
                        }
                        context.fill(silhouette, with: .color(PhoneTransferCalculatorStyle.neutral))
                    }
                    .frame(height: 38)
                    .allowsHitTesting(false)

                    plus()
                        .position(x: plusX, y: 19)
                    message()
                        .opacity(reveal)
                        .accessibilityHidden(reveal < 1)
                        .allowsHitTesting(reveal == 1)
                        .position(x: messageX, y: 19)
                    gift()
                        .opacity(giftReveal * (1 - giftFade) * giftReturnProgress)
                        .blur(radius: giftBlur + 8 * (1 - giftReturnProgress))
                        .accessibilityHidden(giftReveal < 1 || giftCollapse > 0)
                        .allowsHitTesting(giftReveal == 1 && giftCollapse == 0)
                        .position(x: giftX, y: 19)
                }
                .frame(width: contentWidth, height: 38, alignment: .topLeading)
            }
            .scrollDisabled(contentWidth <= geometry.size.width)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .defaultScrollAnchor(.leading)
            // Keep the taller gift and disappearance blur visible vertically.
            // The sheet clips the row at the screen's horizontal edges.
            .scrollClipDisabled()
            .accessibilityIdentifier("transfer-chip-row")
        }
    }

    /// Monotone cubic interpolation passes through each silhouette without
    /// stopping at every stage or overshooting the capsule's dimensions.
    private func interpolate(_ value: CGFloat, through keys: [(CGFloat, CGFloat)]) -> CGFloat {
        let index = (0..<(keys.count - 1)).first { value <= keys[$0 + 1].0 } ?? keys.count - 2
        let (start, a) = keys[index]
        let (end, b) = keys[index + 1]
        let span = end - start
        let t = min(max((value - start) / span, 0), 1)
        func tangent(at i: Int) -> CGFloat {
            guard i > 0, i < keys.count - 1 else { return 0 }
            let before = (keys[i].1 - keys[i - 1].1) / (keys[i].0 - keys[i - 1].0)
            let after = (keys[i + 1].1 - keys[i].1) / (keys[i + 1].0 - keys[i].0)
            guard before * after > 0 else { return 0 }
            return 2 * before * after / (before + after)
        }
        return (2 * t * t * t - 3 * t * t + 1) * a
            + (t * t * t - 2 * t * t + t) * span * tangent(at: index)
            + (-2 * t * t * t + 3 * t * t) * b
            + (t * t * t - t * t) * span * tangent(at: index + 1)
    }

    private func phase(from start: CGFloat, to end: CGFloat) -> CGFloat {
        let fraction = linearPhase(from: start, to: end)
        return fraction * fraction * (3 - 2 * fraction)
    }

    private func phase(_ value: CGFloat, from start: CGFloat, to end: CGFloat) -> CGFloat {
        let fraction = min(max((value - start) / (end - start), 0), 1)
        return fraction * fraction * (3 - 2 * fraction)
    }

    private func linearPhase(from start: CGFloat, to end: CGFloat) -> CGFloat {
        min(max((progress - start) / (end - start), 0), 1)
    }

    // One horizontal overshoot and return, with no secondary oscillations.
    // The timeline stays monotonic so opacity never flickers during the bounce.
    private func settlingBounce(from start: CGFloat) -> CGFloat {
        settlingBounce(progress, from: start)
    }

    private func settlingBounce(_ value: CGFloat, from start: CGFloat) -> CGFloat {
        let fraction = min(max((value - start) / (1 - start), 0), 1)
        return sin(.pi * fraction) * pow(1 - fraction, 2)
    }

    private func sample(_ values: [CGFloat]) -> CGFloat {
        let position = min(max(progress, 0), 1) * CGFloat(values.count - 1)
        let index = min(Int(position), values.count - 2)
        let fraction = position - CGFloat(index)
        let eased = fraction * fraction * (3 - 2 * fraction)
        return values[index] + (values[index + 1] - values[index]) * eased
    }
}

/// The capsule and its curved bridge form one opaque surface. During pinching,
/// the attachment points approach the circles' equators along with the waist.
private struct PhoneTransferCalculatorInstallmentBubble: Shape {
    var plusCenterX: CGFloat
    var neckThickness: CGFloat
    var pinch: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = rect.height / 2
        var path = Path(roundedRect: rect, cornerRadius: radius)
        guard neckThickness > 0, plusCenterX < radius else { return path }
        let waistY = radius - neckThickness / 2
        let attachmentY = min(5, waistY * 0.45)
        let y = attachmentY + (radius - attachmentY) * pinch
        let dx = sqrt(max(0, radius * radius - pow(radius - y, 2)))
        let left = plusCenterX + dx
        let right = radius - dx
        guard right > left else { return path }
        let middle = (left + right) / 2
        let reach = (middle - left) * 0.55
        let tangentRise = min(max(0, waistY - y), reach * dx / max(0.01, radius - y))
        path.move(to: CGPoint(x: left, y: y))
        path.addCurve(to: CGPoint(x: middle, y: waistY),
                      control1: CGPoint(x: left + reach, y: y + tangentRise),
                      control2: CGPoint(x: middle - reach / 2, y: waistY))
        path.addCurve(to: CGPoint(x: right, y: y),
                      control1: CGPoint(x: middle + reach / 2, y: waistY),
                      control2: CGPoint(x: right - reach, y: y + tangentRise))
        path.addLine(to: CGPoint(x: right, y: rect.height - y))
        path.addCurve(to: CGPoint(x: middle, y: rect.height - waistY),
                      control1: CGPoint(x: right - reach, y: rect.height - y - tangentRise),
                      control2: CGPoint(x: middle + reach / 2, y: rect.height - waistY))
        path.addCurve(to: CGPoint(x: left, y: rect.height - y),
                      control1: CGPoint(x: middle - reach / 2, y: rect.height - waistY),
                      control2: CGPoint(x: left + reach, y: rect.height - y - tangentRise))
        path.closeSubpath()
        return path
    }
}

private enum PhoneTransferCalculatorStyle {
    static let text = Color("PhoneTransferCalculator-PhoneTransfer-text-primary")
    static let secondary = Color("PhoneTransferCalculator-PhoneTransfer-text-secondary")
    static let neutral = Color("PhoneTransferCalculator-PhoneTransfer-background-neutral-1")
    // Flatten the translucent chip token over the white screen so the bubble
    // and plus don't darken where their silhouettes overlap.
    static let chipSurface: Color = {
        let color = UIColor(named: "PhoneTransferCalculator-PhoneTransfer-background-neutral-1") ?? .secondarySystemBackground
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return Color(uiColor: UIColor(red: 1 + (red - 1) * alpha,
                                      green: 1 + (green - 1) * alpha,
                                      blue: 1 + (blue - 1) * alpha,
                                      alpha: 1))
    }()
    static let card = Color("PhoneTransferCalculator-PhoneTransfer-background-neutral-1-on-base")
    static let blue = Color("PhoneTransferCalculator-PhoneTransfer-background-accent-2")
    static let yellow = Color("PhoneTransferCalculator-PhoneTransfer-background-accent-1")
}

#Preview { NavigationStack { PhoneTransferCalculatorView() } }
