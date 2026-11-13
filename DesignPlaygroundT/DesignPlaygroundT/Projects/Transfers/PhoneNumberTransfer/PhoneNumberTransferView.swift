import SwiftUI

enum TransferAmountFlow: String, Identifiable {
    case phoneTransfer
    case topUp
    case betweenAccounts

    var id: String { rawValue }
}

enum TransferScenarioData {
    static let blackAccountBalance = "15 568 ₽"
}

struct PhoneNumberTransferView: View {
    var flow: TransferAmountFlow = .phoneTransfer

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rawDigits = ""
    @State private var settledAmountDigits = ""
    @State private var isAmountFocused = true
    @State private var message = ""
    @State private var showsMessage = false
    @State private var messageRise: CGFloat = 0
    @State private var messageOpacity: CGFloat = 0
    @State private var messageCollapse: CGFloat = 0
    @State private var messageShrink: CGFloat = 0
    @State private var messageBlur: CGFloat = 0
    @State private var messageFade: CGFloat = 0
    @State private var messageLabelOpacity = 1.0
    @State private var removingMessage = false
    @State private var restoringMessageFromInstallment = false
    @State private var messageReturnSlide: CGFloat = 0
    @State private var messageReturnRowProgress: CGFloat = 0
    @State private var messageReturnOpacity: CGFloat = 0
    @State private var restoringMessage = false
    @State private var messageBubbleProgress: CGFloat = 0
    @State private var messageAnimationTask: Task<Void, Never>?
    @State private var messageDraft = ""
    @State private var messagePostcard: String?
    @FocusState private var isMessageFocused: Bool
    @State private var showsInstallments = false
    @State private var selectedInstallment: PhoneTransferInstallmentPlan = .threeMonths
    @State private var hasConfirmedInstallment = false
    @State private var usesConfirmedInstallmentRow = false
    @State private var showsInstallmentRemovalAlert = false
    @State private var showsInstallmentMinimumToast = false
    @State private var installmentToastTask: Task<Void, Never>?
    @State private var suppressesGiftAfterInstallment = false
    @State private var confirmedChipRemoving = false
    @State private var confirmedChipCollapse: CGFloat = 0
    @State private var confirmedChipScale: CGFloat = 0
    @State private var confirmedChipFade: CGFloat = 0
    @State private var confirmedChipBlur: CGFloat = 0
    @State private var confirmedChipLabelOpacity: Double = 1
    @State private var confirmedPairReturn: CGFloat = 0
    @State private var confirmedChipScrollOffset: CGFloat = 0
    @State private var confirmedChipScrollPosition = ScrollPosition(x: 0)
    @State private var installmentConfirmationPending = false
    @State private var confirmedChipEntrance: CGFloat = 0
    @State private var confirmedChipOpacity: Double = 0
    @State private var confirmedChipTask: Task<Void, Never>?
    @State private var showsPostcards = false
    @State private var selectedPostcard: String?
    @State private var postcardEntranceProgress: CGFloat = 1
    @State private var showsPostcardRemoveButton = false
    @State private var postcardRemovalProgress: CGFloat = 0
    @State private var postcardLayoutRelease: CGFloat = 0
    @State private var postcardGiftReturnProgress: CGFloat = 1
    @State private var showsAttachedPostcardPreview = false
    @State private var notice: String?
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
    @State private var betweenAccountsInstallmentEntrance: CGFloat = 0
    @State private var betweenAccountsInstallmentOpacity: Double = 0
    @State private var betweenAccountsInstallmentCollapseProgress: CGFloat = 0
    @State private var betweenAccountsInstallmentDisappearanceProgress: CGFloat = 0
    @State private var betweenAccountsInstallmentFadeProgress: CGFloat = 0
    @State private var betweenAccountsInstallmentBlurProgress: CGFloat = 0
    @State private var betweenAccountsInstallmentExitProgress: CGFloat = 0
    @State private var betweenAccountsInstallmentLabelOpacity: Double = 1
    @State private var betweenAccountsInstallmentCollapseID = 0
    @State private var amountSettleTask: Task<Void, Never>?

    private var showsAmountSuggestions: Bool {
        flow == .topUp || flow == .betweenAccounts
    }

    private var amountSuggestionCount: Int {
        showsAmountSuggestions ? 3 : 0
    }

    var body: some View {
        ZStack {
            transferScreen
                .ignoresSafeArea(.keyboard)
                .allowsHitTesting(!showsMessage)
                .accessibilityHidden(showsMessage)
            if showsMessage {
                messageComposer
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .preferredColorScheme(.light)
    }

    private var transferScreen: some View {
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
                            TopUpMoreMenu()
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
                            deleteImage: Image("PhoneTransfer-delete"),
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
            .overlay(alignment: .top) {
                if showsInstallmentMinimumToast {
                    Text("Перевести в рассрочку\nможно только от 500 ₽")
                        .font(.system(size: 15))
                        .tracking(-0.24)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 15)
                        .background(.white, in: .rect(cornerRadius: 24))
                        .shadow(color: .black.opacity(0.12), radius: 17, y: 6)
                        .padding(.top, geometry.safeAreaInsets.top + 16)
                        .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : -8)))
                        .accessibilityIdentifier("installment-minimum-toast")
                        .allowsHitTesting(false)
                }
            }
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
            betweenAccountsInstallmentCollapseID += 1
            amountSettleTask?.cancel()
            confirmedChipTask?.cancel()
            messageAnimationTask?.cancel()
            restoringMessage = false
            restoringMessageFromInstallment = false
            if removingMessage {
                finishMessageRemoval()
            } else if !message.isEmpty {
                messageRise = 1
                messageOpacity = 1
            }
            installmentToastTask?.cancel()
            showsInstallmentMinimumToast = false
            if confirmedChipRemoving {
                finishConfirmedInstallmentRemoval(restoreOffer: false)
            }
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
            do { try await Task.sleep(for: .milliseconds(400)) }
            catch { return }
            withAnimation(.easeOut(duration: 0.20)) { plusOpacity = 1 }
            withAnimation(.spring(duration: 0.30, bounce: 0.2)) { plusEntrance = 1 }
            do { try await Task.sleep(for: .milliseconds(330)) }
            catch { return }
            withAnimation(.easeInOut(duration: 0.62), completionCriteria: .removed) {
                chipProgress = 1
            } completion: {
                animateTransferGiftCollapse()
            }
        }
        .sheet(isPresented: $showsPostcards, onDismiss: animateSelectedPostcardEntrance) {
            PostcardPickerView(select: preparePostcard)
        }
        .fullScreenCover(isPresented: $showsInstallments, onDismiss: revealConfirmedInstallment) {
            PhoneTransferInstallmentView(selection: $selectedInstallment, onConfirm: confirmInstallment)
        }
        .alert("Перевод", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("Понятно", role: .cancel) { notice = nil }
        } message: { Text(notice ?? "") }
        .background {
            InstallmentRemovalAlertPresenter(isPresented: $showsInstallmentRemovalAlert,
                                             onConfirm: removeConfirmedInstallment)
        }
    }

    private func openMessage() {
        messageDraft = message
        messagePostcard = selectedPostcard
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            showsMessage = true
        }
    }

    private func preparePostcard(_ asset: String) {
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

    private func saveMessage() {
        isMessageFocused = false
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            showsMessage = false
        }
        let text = messageDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            removeMessage()
        } else if message.isEmpty {
            message = text
            messageAnimationTask = Task { @MainActor in
                if !reduceMotion {
                    do { try await Task.sleep(for: .milliseconds(300)) }
                    catch { return }
                }
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) { messageOpacity = 1 }
                withAnimation(reduceMotion ? nil : .spring(duration: 0.48, bounce: 0.4)) { messageRise = 1 }
            }
        } else {
            message = text
        }
        if let messagePostcard, messagePostcard != selectedPostcard {
            setAmountFocused(false)
            preparePostcard(messagePostcard)
            animateSelectedPostcardEntrance()
        }
    }

    private var messageComposer: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            TextField(
                "Сообщение", text: $messageDraft,
                prompt: Text("Сообщение").foregroundStyle(Color(red: 0.57, green: 0.6, blue: 0.64)),
                axis: .vertical
            )
            .font(.system(size: 30, weight: .bold))
            .foregroundStyle(.black)
            .multilineTextAlignment(.center)
            .lineLimit(1...3)
            .focused($isMessageFocused)
            .accessibilityIdentifier("transfer-message-input")
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 8) {
                if (Int(rawDigits) ?? 0) < 500 && !hasConfirmedInstallment {
                    ForEach(1...3, id: \.self) { index in
                        let asset = "PhoneTransfer-postcard-\(index)"
                        Button {
                            messagePostcard = messagePostcard == asset ? nil : asset
                        } label: {
                            Image(asset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 48, height: 86)
                                .clipShape(.rect(cornerRadius: 12))
                                .overlay {
                                    if messagePostcard == asset {
                                        RoundedRectangle(cornerRadius: 12).strokeBorder(TransferStyle.blue, lineWidth: 2)
                                    }
                                }
                        }
                        .accessibilityLabel("Открытка \(index)")
                        .accessibilityAddTraits(messagePostcard == asset ? .isSelected : [])
                    }
                    Button {
                        saveMessage()
                        showsPostcards = true
                    } label: {
                        Image("PhoneTransfer-menu-gift-blue")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                            .frame(width: 48, height: 86)
                            .background(TransferStyle.neutral, in: .rect(cornerRadius: 12))
                    }
                    .accessibilityLabel("Все открытки")
                }
                Spacer(minLength: 0)
                Button(action: saveMessage) {
                    Text("Готово")
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .frame(height: 44)
                        .background(TransferStyle.blue, in: .rect(cornerRadius: 12))
                }
                .accessibilityIdentifier("transfer-message-done")
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Rectangle().fill(.regularMaterial)
                .overlay(.white.opacity(0.72))
                .ignoresSafeArea()
        }
        .onAppear { isMessageFocused = true }
        .accessibilityAction(.escape, saveMessage)
    }

    private func removeMessage() {
        guard !message.isEmpty, !removingMessage else { return }
        messageAnimationTask?.cancel()
        guard !reduceMotion else { finishMessageRemoval(); return }
        removingMessage = true
        withAnimation(.easeOut(duration: 0.12)) { messageLabelOpacity = 0 }
        withAnimation(.easeInOut(duration: 0.28)) { messageCollapse = 1 }
        withAnimation(.easeInOut(duration: 0.48)) { messageBlur = 1 }
        withAnimation(.easeInOut(duration: 0.48).delay(0.10)) { messageFade = 1 }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.72).delay(0.32)) { messageShrink = 1 }
        messageAnimationTask = Task { @MainActor in
            // The outgoing chip finishes fading at 580 ms.
            do { try await Task.sleep(for: .milliseconds(580)) }
            catch { return }
            let nextToPlus = usesConfirmedInstallmentRow
                || (selectedPostcard != nil ? !isAmountFocused : transferInstallmentProgress == 0)
            if !usesConfirmedInstallmentRow, selectedPostcard == nil,
               transferInstallmentProgress == 1, transferInstallmentExitProgress == 0 {
                restoringMessageFromInstallment = true
                messageReturnSlide = 0
                messageReturnRowProgress = 0
                messageReturnOpacity = 0
                finishMessageRemoval()
                do { try await Task.sleep(for: .milliseconds(16)) }
                catch { return }
                withAnimation(.easeOut(duration: 0.22)) { messageReturnOpacity = 1 }
                withAnimation(.linear(duration: 0.48)) { messageReturnRowProgress = 1 }
                withAnimation(.spring(duration: 0.48, bounce: 0.4), completionCriteria: .removed) {
                    messageReturnSlide = 1
                } completion: {
                    restoringMessageFromInstallment = false
                }
                return
            }
            restoringMessage = nextToPlus
            messageBubbleProgress = 0
            guard nextToPlus else {
                withAnimation(.easeInOut(duration: 0.22)) { finishMessageRemoval() }
                return
            }
            finishMessageRemoval()
            do { try await Task.sleep(for: .milliseconds(16)) }
            catch { return }
            withAnimation(.easeInOut(duration: 0.52), completionCriteria: .removed) {
                messageBubbleProgress = 1
            } completion: {
                restoringMessage = false
            }
        }
    }

    private var messageOrderProgress: CGFloat {
        if restoringMessage {
            // Make room for the returning chip while its capsule grows.
            return 1 - ReturningMessageBubble.trailingEdgeProgress(at: messageBubbleProgress)
        }
        return messageRise
    }

    private func finishMessageRemoval() {
        message = ""
        removingMessage = false
        messageRise = 0
        messageOpacity = 0
        messageCollapse = 0
        messageShrink = 0
        messageBlur = 0
        messageFade = 0
        messageLabelOpacity = 1
    }

    private func messageChip(neutralBackground: Bool) -> some View {
        ZStack {
            if message.isEmpty && restoringMessage {
                ReturningMessageBubble(progress: messageBubbleProgress)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            } else if message.isEmpty {
                Button(action: openMessage) {
                    Text("Сообщение")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 116, height: 38)
                        .background(neutralBackground || restoringMessageFromInstallment ? TransferStyle.chipSurface : .clear, in: Capsule())
                }
                .offset(x: restoringMessageFromInstallment ? -70 * (1 - messageReturnSlide) : 0)
                .blur(radius: restoringMessageFromInstallment ? 8 * (1 - messageReturnOpacity) : 0)
                .opacity(restoringMessageFromInstallment ? messageReturnOpacity : 1)
                .allowsHitTesting(!restoringMessageFromInstallment)
                .accessibilityHidden(restoringMessageFromInstallment)
            }
            if !message.isEmpty {
                ZStack {
                    Capsule()
                        .fill(TransferStyle.blue.opacity(0.08))
                        .frame(width: 116 - 78 * messageCollapse, height: 38)
                        .scaleEffect((1 - messageShrink) * (1 - 0.1 * messageShrink))
                        .opacity(1 - messageFade)
                    HStack(spacing: 0) {
                        Button(action: openMessage) {
                            Text(message)
                                .font(.system(size: 15, weight: .semibold))
                                .lineLimit(1)
                                .padding(.leading, 12)
                                .frame(maxWidth: .infinity, minHeight: 38)
                                .contentShape(Rectangle())
                        }
                        Button(action: removeMessage) {
                            Image("Installment-chip-close")
                                .renderingMode(.template)
                                .resizable()
                                .frame(width: 16, height: 16)
                                .frame(width: 34, height: 38)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Удалить сообщение")
                    }
                    .opacity(messageLabelOpacity)
                }
                .foregroundStyle(TransferStyle.blue)
                .blur(radius: 8 * (1 - messageOpacity) + 20 * max(messageBlur, messageShrink))
                .opacity(messageOpacity)
                .offset(y: 20 * (1 - messageRise))
                .allowsHitTesting(!removingMessage && messageOpacity == 1)
                .accessibilityHidden(removingMessage || messageOpacity < 1)
            }
        }
        .buttonStyle(.plain)
        .frame(width: 116, height: 38)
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
            if flow == .betweenAccounts {
                ZStack {
                    amountSuggestions
                    betweenAccountsInstallmentChip
                }
            } else {
                amountSuggestions
            }
        } else if usesConfirmedInstallmentRow {
            confirmedInstallmentAccessories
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
                    amountSuggestion("1 450 ₽", digits: "1450", index: 0, width: 92)
                    amountSuggestion("1 000 ₽", digits: "1000", index: 1, width: 92)
                    amountSuggestion("500 ₽", digits: "500", index: 2, width: 84)
                }
                .frame(maxWidth: .infinity)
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

    private var betweenAccountsInstallmentChip: some View {
        let collapse = betweenAccountsInstallmentCollapseProgress
        let circleScale = 1 - betweenAccountsInstallmentDisappearanceProgress
        let exitScale = 1 - 0.1 * betweenAccountsInstallmentExitProgress

        return Button {
            setAmountFocused(false)
            notice = "Оплата в рассрочку появится в отдельном эксперименте."
        } label: {
            Text("Рассрочка")
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(height: 38)
                .opacity(betweenAccountsInstallmentLabelOpacity)
                .background {
                    GeometryReader { geometry in
                        Capsule()
                            .fill(TransferStyle.neutral)
                            .frame(
                                width: geometry.size.width + (38 - geometry.size.width) * collapse,
                                height: 38
                            )
                            .scaleEffect(circleScale * exitScale)
                            .opacity(1 - betweenAccountsInstallmentFadeProgress)
                            .position(x: geometry.size.width / 2, y: 19)
                    }
                }
        }
        .buttonStyle(.plain)
        .offset(y: 20 * (1 - betweenAccountsInstallmentEntrance))
        .blur(radius: 8 * (1 - betweenAccountsInstallmentOpacity)
              + 20 * max(betweenAccountsInstallmentBlurProgress, betweenAccountsInstallmentExitProgress))
        .opacity(betweenAccountsInstallmentOpacity)
        .allowsHitTesting(betweenAccountsInstallmentEntrance == 1 && collapse == 0 && betweenAccountsInstallmentLabelOpacity == 1)
        .accessibilityHidden(betweenAccountsInstallmentOpacity < 1 || betweenAccountsInstallmentLabelOpacity < 1)
        .accessibilityIdentifier("between-accounts-installment")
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
        if flow != .betweenAccounts {
            collapseTopUpSuggestions()
        }
        scheduleAmountDependentChanges(for: digits)
        setAmountFocused(true)
    }

    // Reserve the thumbnail slot while one postcard view moves between both layouts.
    private var attachedPostcardAccessories: some View {
        HStack(spacing: 12) {
            TransferAccessoriesMenu(
                addPostcard: { setAmountFocused(false); showsPostcards = true },
                addMessage: openMessage,
                payInInstallments: openInstallments,
                addLoanAgreement: { setAmountFocused(false); notice = "Договор займа появится в отдельном эксперименте." }
            )
            .frame(width: 38, height: 38)
            messageChip(neutralBackground: true)
                .offset(x: isAmountFocused && !message.isEmpty ? 50 : 0)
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
            x: width / 2 + (isAmountFocused ? (89 - 128 * messageOrderProgress) : 0),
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
        TransferChipEntrance(progress: chipProgress, installmentProgress: transferInstallmentProgress, installmentExitProgress: transferInstallmentExitProgress, giftReturnProgress: postcardGiftReturnProgress, showsGift: !suppressesGiftAfterInstallment, drawsMessageSurface: message.isEmpty && !restoringMessage && !restoringMessageFromInstallment, placesMessageAfterGift: !message.isEmpty, messageOrderProgress: restoringMessage ? 1 - messageBubbleProgress : messageRise, restoresMessage: restoringMessage, messageSlidesFromInstallment: restoringMessageFromInstallment, plus: {
            TransferAccessoriesMenu(
                addPostcard: { setAmountFocused(false); showsPostcards = true },
                addMessage: openMessage,
                payInInstallments: openInstallments,
                addLoanAgreement: { setAmountFocused(false); notice = "Договор займа появится в отдельном эксперименте." }
            )
            .frame(width: 38, height: 38)
        }, message: {
            messageChip(neutralBackground: false)
        }, gift: {
            Button { setAmountFocused(false); showsPostcards = true } label: {
                Image(selectedPostcard ?? "PhoneTransfer-gifts").resizable().scaledToFit().frame(width: 48, height: 46)
            }
            .accessibilityLabel("Подарок")
            .accessibilityHidden(transferGiftIsCollapsed)
        }, installment: {
            Button(action: openInstallments) {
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
        .modifier(MessageReturnRowBounce(progress: messageReturnRowProgress))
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

    private var confirmedInstallmentAccessories: some View {
        let title = selectedInstallment.chipTitle
        let labelWidth = ceil((title as NSString).size(withAttributes: [
            .font: UIFont.systemFont(ofSize: 15, weight: .semibold)
        ]).width)
        // Figma: 14pt before the label, 8pt before the 16pt cross, 10pt after it.
        let chipWidth = labelWidth + 48

        return GeometryReader { geometry in
            let rowWidth = 178 + chipWidth
            let finalLeading = max(16, (geometry.size.width - rowWidth) / 2)
            let initialLeading = max(16, (geometry.size.width - 166) / 2)
            let expandedPairLeading = initialLeading + (finalLeading - initialLeading) * confirmedChipEntrance
            // Return the pair to the visible viewport's center even if the user
            // scrolled to the cross. Keep the disappearing chip at its own center.
            let returnLeading = initialLeading + confirmedChipScrollOffset
            let pairLeading = expandedPairLeading + (returnLeading - expandedPairLeading) * confirmedPairReturn
            ScrollView(.horizontal, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    TransferAccessoriesMenu(
                        addPostcard: { setAmountFocused(false); showsPostcards = true },
                        addMessage: openMessage,
                        payInInstallments: openInstallments,
                        addLoanAgreement: { notice = "Договор займа появится в отдельном эксперименте." }
                    )
                    .frame(width: 38, height: 38)
                    .position(x: pairLeading + 19, y: 19)

                    messageChip(neutralBackground: true)
                    .position(x: pairLeading + 108, y: 19)

                    ZStack {
                        Capsule()
                            .fill(TransferStyle.blue.opacity(0.08))
                            .frame(width: chipWidth + (38 - chipWidth) * confirmedChipCollapse, height: 38)
                            .scaleEffect((1 - confirmedChipScale) * (1 - 0.1 * confirmedChipScale))
                            .opacity(1 - confirmedChipFade)
                        HStack(spacing: 0) {
                        Button(action: openInstallments) {
                            Text(title)
                                .font(.system(size: 15, weight: .semibold))
                                .lineLimit(1)
                                .padding(.leading, 14)
                                .padding(.trailing, 4)
                                .frame(height: 38)
                        }
                        .accessibilityIdentifier("transfer-confirmed-installment")
                        Button { showsInstallmentRemovalAlert = true } label: {
                            Image("Installment-chip-close")
                                .renderingMode(.template)
                                .resizable()
                                .frame(width: 16, height: 16)
                                .padding(.leading, 4)
                                .padding(.trailing, 10)
                                .frame(height: 38)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Убрать рассрочку")
                        }
                        .opacity(confirmedChipLabelOpacity)
                    }
                    .foregroundStyle(TransferStyle.blue)
                    .frame(width: chipWidth, height: 38)
                    .blur(radius: 8 * (1 - confirmedChipOpacity) + 20 * max(confirmedChipBlur, confirmedChipScale))
                    .opacity(confirmedChipOpacity)
                    .allowsHitTesting(hasConfirmedInstallment && !confirmedChipRemoving && confirmedChipOpacity == 1)
                    .accessibilityHidden(!hasConfirmedInstallment || confirmedChipRemoving || confirmedChipOpacity < 1)
                    // Fix X at its final position; only the existing pair slides.
                    // The scroll content also stays fixed to avoid horizontal drift.
                    .position(x: finalLeading + 178 + chipWidth / 2,
                              y: 19 + 20 * (1 - confirmedChipEntrance))
                }
                .frame(width: hasConfirmedInstallment ? max(geometry.size.width, finalLeading + rowWidth + 16) : geometry.size.width, height: 38)
            }
            .scrollPosition($confirmedChipScrollPosition)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.x } action: { _, offset in
                confirmedChipScrollOffset = offset
            }
            .scrollDisabled(!hasConfirmedInstallment || confirmedChipRemoving || rowWidth + 32 <= geometry.size.width)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .scrollClipDisabled()
        }
        .frame(height: 38)
        .buttonStyle(.plain)
        .accessibilityIdentifier("transfer-confirmed-chip-row")
    }

    private var transferCard: some View {
        VStack(spacing: 0) {
            if flow == .topUp {
                transferRow(title: "23 876 ₽", subtitle: "с Альфа-Карта", account: false)
            } else if flow == .betweenAccounts {
                transferRow(title: "1 450 ₽", subtitle: "с Платинум", account: true, selectionNotice: "Выбран счёт списания: Платинум.")
            } else {
                transferRow(title: TransferScenarioData.blackAccountBalance, subtitle: "с Black", account: true)
            }
            HStack {
                Image("PhoneTransfer-arrow").resizable().frame(width: 16, height: 16)
                    .accessibilityHidden(true)
                Spacer()
            }.padding(.leading, 28)
            if flow == .topUp {
                transferRow(title: TransferScenarioData.blackAccountBalance, subtitle: "на Black", account: true)
            } else if flow == .betweenAccounts {
                transferRow(title: TransferScenarioData.blackAccountBalance, subtitle: "на Black", account: true, selectionNotice: "Выбран счёт зачисления: Black.")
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
        Button { setAmountFocused(false); notice = selectionNotice ?? (account ? "Счёт для перевода: Black. Доступно \(TransferScenarioData.blackAccountBalance)." : "Получатель: Игорь Б., +7 921 999-88-77.") } label: {
            HStack(spacing: 16) {
                Group {
                    if account {
                        Image("PhoneTransfer-account").resizable()
                            .frame(width: 40, height: 40)
                    } else {
                        Image("PhoneTransfer-bank").resizable().scaledToFill()
                            .frame(width: 40, height: 40).clipShape(.circle)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 17, weight: .bold))
                    Text(subtitle).font(.system(size: 15))
                }
                Spacer(minLength: 0)
                Image("PhoneTransfer-down").renderingMode(.template).resizable().frame(width: 16, height: 16).foregroundStyle(Color(red: 0, green: 16/255, blue: 36/255).opacity(0.22))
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
                    Image("PhoneTransfer-right").renderingMode(.template).resizable().frame(width: 5.25, height: 12)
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
        let widths: [CGFloat] = [92, 92, 84]
        let gap: CGFloat = 8
        let rowWidth = widths.reduce(0, +) + CGFloat(widths.count - 1) * gap
        let leading = widths.prefix(index).reduce(0, +) + CGFloat(index) * gap
        let initialCenter = leading + widths[index] / 2 - rowWidth / 2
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
                if isZeroAmount(digits) {
                    hideBetweenAccountsInstallment()
                    showTopUpSuggestionsIfNeeded()
                } else {
                    collapseTopUpSuggestions()
                    if flow == .betweenAccounts {
                        do { try await Task.sleep(for: .milliseconds(300)) }
                        catch { return }
                        guard !Task.isCancelled, rawDigits == digits else { return }
                        showBetweenAccountsInstallment()
                    }
                }
            } else {
                updateTransferGiftCollapse(for: digits)
            }
        }
    }

    private func showBetweenAccountsInstallment() {
        guard flow == .betweenAccounts, betweenAccountsInstallmentEntrance == 0 else { return }
        betweenAccountsInstallmentCollapseID += 1
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            betweenAccountsInstallmentCollapseProgress = 0
            betweenAccountsInstallmentDisappearanceProgress = 0
            betweenAccountsInstallmentFadeProgress = 0
            betweenAccountsInstallmentBlurProgress = 0
            betweenAccountsInstallmentExitProgress = 0
            betweenAccountsInstallmentLabelOpacity = 1
            betweenAccountsInstallmentOpacity = 0
            betweenAccountsInstallmentEntrance = 0
        }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
            betweenAccountsInstallmentOpacity = 1
        }
        withAnimation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.2)) {
            betweenAccountsInstallmentEntrance = 1
        }
    }

    private func hideBetweenAccountsInstallment() {
        guard flow == .betweenAccounts,
              betweenAccountsInstallmentOpacity > 0,
              betweenAccountsInstallmentCollapseProgress == 0,
              betweenAccountsInstallmentLabelOpacity == 1 else { return }
        betweenAccountsInstallmentCollapseID += 1
        let collapseID = betweenAccountsInstallmentCollapseID
        guard !reduceMotion else {
            betweenAccountsInstallmentLabelOpacity = 0
            betweenAccountsInstallmentCollapseProgress = 1
            betweenAccountsInstallmentDisappearanceProgress = 1
            betweenAccountsInstallmentFadeProgress = 1
            betweenAccountsInstallmentBlurProgress = 1
            betweenAccountsInstallmentExitProgress = 1
            betweenAccountsInstallmentOpacity = 0
            betweenAccountsInstallmentEntrance = 0
            return
        }

        // Match the amount suggestions: the label clears as the capsule narrows,
        // then its circle shrinks into the center while blurring and fading.
        withAnimation(.easeOut(duration: 0.12), completionCriteria: .removed) {
            betweenAccountsInstallmentLabelOpacity = 0
        } completion: {
            guard betweenAccountsInstallmentCollapseID == collapseID,
                  betweenAccountsInstallmentLabelOpacity == 0 else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72).delay(0.20)) {
                betweenAccountsInstallmentDisappearanceProgress = 1
            }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72).delay(0.20)) {
                betweenAccountsInstallmentExitProgress = 1
            }
        }
        withAnimation(.easeInOut(duration: 0.28)) {
            betweenAccountsInstallmentCollapseProgress = 1
        }
        withAnimation(.easeInOut(duration: 0.48)) {
            betweenAccountsInstallmentBlurProgress = 1
        }
        withAnimation(.easeInOut(duration: 0.48).delay(0.10), completionCriteria: .removed) {
            betweenAccountsInstallmentFadeProgress = 1
        } completion: {
            guard betweenAccountsInstallmentCollapseID == collapseID else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                betweenAccountsInstallmentOpacity = 0
                betweenAccountsInstallmentEntrance = 0
            }
        }
    }

    private func updateTransferGiftCollapse(for digits: String) {
        guard flow == .phoneTransfer, !usesConfirmedInstallmentRow else { return }
        let shouldCollapse = (Int(digits) ?? 0) >= 500
        if !shouldCollapse, suppressesGiftAfterInstallment {
            // Restore the gift below the threshold, including after cancellation.
            // Start at the centered pair's position, then make room as it fades in.
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                suppressesGiftAfterInstallment = false
                postcardGiftReturnProgress = 0
            }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) {
                postcardGiftReturnProgress = 1
            }
        }
        guard shouldCollapse != transferGiftIsCollapsed else { return }
        transferGiftIsCollapsed = shouldCollapse
        // Let the gift finish appearing before starting its collapse, even when
        // the user enters the threshold amount during the accessory entrance.
        guard chipProgress == 1 else { return }
        animateTransferGiftCollapse()
    }

    private func animateTransferGiftCollapse() {
        guard !usesConfirmedInstallmentRow else { return }
        if transferGiftIsCollapsed {
            // The geometry supplies a continuous curve through the reference
            // silhouettes. A monotonic clock also keeps the late label fade stable.
            withAnimation(reduceMotion ? nil : .linear(duration: 0.44)) {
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

    private func confirmInstallment() {
        confirmedChipTask?.cancel()
        // Prepare the centered + / message pair behind the modal. Start the
        // chip entrance only after the modal has finished dismissing.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            hasConfirmedInstallment = true
            usesConfirmedInstallmentRow = true
            confirmedChipRemoving = false
            confirmedChipCollapse = 0
            confirmedChipScale = 0
            confirmedChipFade = 0
            confirmedChipBlur = 0
            confirmedChipLabelOpacity = 1
            confirmedPairReturn = 0
            confirmedChipScrollPosition.scrollTo(x: 0)
            confirmedChipScrollOffset = 0
            installmentConfirmationPending = true
            confirmedChipEntrance = 0
            confirmedChipOpacity = 0
            selectedPostcard = nil
            showsPostcardRemoveButton = false
        }
    }

    private func revealConfirmedInstallment() {
        guard installmentConfirmationPending else { return }
        installmentConfirmationPending = false
        confirmedChipTask = Task { @MainActor in
            if !reduceMotion {
                do { try await Task.sleep(for: .milliseconds(300)) }
                catch { return }
            }
            guard !Task.isCancelled, hasConfirmedInstallment else { return }
            // Keep the suggestion fade and rise, with a more pronounced spring.
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                confirmedChipOpacity = 1
            }
            withAnimation(reduceMotion ? nil : .spring(duration: 0.48, bounce: 0.4)) {
                confirmedChipEntrance = 1
            }
        }
    }

    private func removeConfirmedInstallment() {
        guard hasConfirmedInstallment, !confirmedChipRemoving else { return }
        confirmedChipTask?.cancel()
        confirmedChipRemoving = true
        if reduceMotion {
            finishConfirmedInstallmentRemoval()
            return
        }
        // Match the amount suggestions: fade the label while narrowing, then
        // shrink the circle; the 20pt blur and fade overlap the whole morph.
        withAnimation(.easeOut(duration: 0.12), completionCriteria: .removed) {
            confirmedChipLabelOpacity = 0
        } completion: {
            guard confirmedChipRemoving else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72).delay(0.20)) {
                confirmedChipScale = 1
            }
        }
        withAnimation(.easeInOut(duration: 0.28)) { confirmedChipCollapse = 1 }
        withAnimation(.easeInOut(duration: 0.48)) { confirmedChipBlur = 1 }
        withAnimation(.easeInOut(duration: 0.48).delay(0.10)) { confirmedChipFade = 1 }
        withAnimation(.spring(duration: 0.48, bounce: 0.4)) { confirmedPairReturn = 1 }
        confirmedChipTask = Task { @MainActor in
            do { try await Task.sleep(for: .milliseconds(800)) }
            catch { return }
            guard !Task.isCancelled, confirmedChipRemoving else { return }
            finishConfirmedInstallmentRemoval()
        }
    }

    private func finishConfirmedInstallmentRemoval(restoreOffer: Bool = true) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            hasConfirmedInstallment = false
            confirmedChipRemoving = false
            confirmedChipOpacity = 0
            confirmedChipEntrance = 0
            confirmedPairReturn = 0
            confirmedChipScrollPosition.scrollTo(x: 0)
            confirmedChipScrollOffset = 0
            // Both rows now share the same centered + / message positions.
            // Reset the offer behind the outgoing chip before replaying its bubble entrance.
            suppressesGiftAfterInstallment = true
            usesConfirmedInstallmentRow = false
            transferGiftIsCollapsed = false
            transferInstallmentProgress = 0
            transferInstallmentExitProgress = 0
        }
        guard restoreOffer else { return }
        confirmedChipTask = Task { @MainActor in
            do { try await Task.sleep(for: .milliseconds(50)) }
            catch { return }
            guard !Task.isCancelled, !hasConfirmedInstallment else { return }
            updateTransferGiftCollapse(for: rawDigits)
        }
    }

    private func openInstallments() {
        guard (Int(rawDigits) ?? 0) >= 500 else {
            installmentToastTask?.cancel()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                showsInstallmentMinimumToast = true
            }
            UIAccessibility.post(notification: .announcement,
                                 argument: "Перевести в рассрочку можно только от 500 рублей")
            installmentToastTask = Task { @MainActor in
                do { try await Task.sleep(for: .seconds(3)) }
                catch { return }
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.2)) { showsInstallmentMinimumToast = false }
            }
            return
        }
        installmentToastTask?.cancel()
        showsInstallmentMinimumToast = false
        setAmountFocused(false)
        showsInstallments = true
    }

    private func setAmountFocused(_ focused: Bool) {
        guard isAmountFocused != focused else { return }
        withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.9)) {
            isAmountFocused = focused
        }
    }
}

/// One coordinate system keeps the initial circle at the actual row midpoint.
private struct TransferChipEntrance<Plus: View, Message: View, Gift: View, Installment: View>: View, Animatable {
    var progress: CGFloat
    var installmentProgress: CGFloat
    var installmentExitProgress: CGFloat
    var giftReturnProgress: CGFloat = 1
    var showsGift = true
    var drawsMessageSurface = true
    var placesMessageAfterGift = false
    var messageOrderProgress: CGFloat = 0
    var restoresMessage = false
    var messageSlidesFromInstallment = false
    @ViewBuilder var plus: () -> Plus
    @ViewBuilder var message: () -> Message
    @ViewBuilder var gift: () -> Gift
    @ViewBuilder var installment: () -> Installment

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<AnimatablePair<CGFloat, CGFloat>, CGFloat>> {
        get { AnimatablePair(AnimatablePair(progress, installmentProgress), AnimatablePair(AnimatablePair(installmentExitProgress, giftReturnProgress), messageOrderProgress)) }
        set {
            progress = newValue.first.first
            installmentProgress = newValue.first.second
            installmentExitProgress = newValue.second.first.first
            giftReturnProgress = newValue.second.first.second
            messageOrderProgress = newValue.second.second
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let center = geometry.size.width / 2
            // Keep the continuous slide, then overshoot and settle together.
            let movement = linearPhase(from: 0, to: 0.7)
            let bounce = settlingBounce(from: 0.7)
            let basePlusX = center - (showsGift ? 95 : 64) * movement - 18 * bounce
            let baseMessageX = center + (showsGift ? -6 : 25) * movement - 5 * bounce
            // Finish the bubble expansion first, then use the same single
            // horizontal overshoot as the row's opening animation.
            let installmentTime = min(max(installmentProgress, 0), 1)
            let installmentValue = min(installmentTime / 0.7, 1)
            let installmentBounce = chipOvershoot(installmentTime, from: 0.7)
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
                + 5 * installmentBounce
            let exitTime = min(max(installmentExitProgress, 0), 1)
            let exit = phase(exitTime, from: 0, to: 1)
            let layoutPresence = 1 - phase(exitTime, from: 0, to: 0.7)
            // Reuse the opening row's single overshoot in the return direction.
            // Only the remaining row moves; the disappearing chip stays centred.
            let exitBounce = chipOvershoot(exitTime, from: 0.7)
            // The attached-card pair sits 31pt to the right. Start the
            // returning row there, then slide it left as the gift fades in.
            let postcardReturnShift = 31 * (1 - giftReturnProgress)
            let plusX = basePlusX + (entryPlusX - basePlusX) * layoutPresence
                + 8 * exitBounce + postcardReturnShift
            let messageX = baseMessageX + (entryMessageX - baseMessageX) * layoutPresence
                - 12 * exitBounce + postcardReturnShift
            let installmentX = settledPlusX - 19 + lobeOffset + entryWidth / 2
                + 12 * installmentBounce + postcardReturnShift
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
            let giftReveal = showsGift ? phase(from: 0.5, to: 0.7) : 0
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
            let giftPresence = giftReveal * (1 - giftFade) * giftReturnProgress
            let trailingMessageX = messageX + (placesMessageAfterGift ? 60 * giftPresence : 0)
            let giftOrder = restoresMessage
                ? 1 - ReturningMessageBubble.trailingEdgeProgress(at: 1 - messageOrderProgress)
                : messageOrderProgress
            let orderedGiftX = giftX - 128 * giftOrder * giftPresence
            let messageTrailingEdge = trailingMessageX + width / 2
            let giftTrailingEdge = giftPresence > 0 ? orderedGiftX + 24 : 0
            let contentWidth = max(geometry.size.width, max(messageTrailingEdge, giftTrailingEdge) + 16)

            ScrollView(.horizontal, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    ZStack {
                        TransferInstallmentBubble(
                            plusCenterX: plusX - (installmentX - installmentWidth / 2),
                            neckThickness: installmentNeck,
                            pinch: pinch
                        )
                        .fill(TransferStyle.chipSurface)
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
                        if drawsMessageSurface {
                            silhouette.addRoundedRect(in: CGRect(x: messageX - width / 2, y: 0, width: width, height: 38), cornerSize: CGSize(width: 19, height: 19))
                        }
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
                        context.fill(silhouette, with: .color(TransferStyle.neutral))
                    }
                    .frame(height: 38)
                    .allowsHitTesting(false)

                    plus()
                        .position(x: plusX, y: 19)
                    message()
                        .opacity(reveal)
                        .accessibilityHidden(reveal < 1)
                        .allowsHitTesting(reveal == 1)
                        .position(x: trailingMessageX, y: 19)
                        .zIndex(messageSlidesFromInstallment ? -1 : 0)
                    gift()
                        .opacity(giftReveal * (1 - giftFade) * giftReturnProgress)
                        .blur(radius: giftBlur + 8 * (1 - giftReturnProgress))
                        .accessibilityHidden(giftReveal < 1 || giftCollapse > 0)
                        .allowsHitTesting(giftReveal == 1 && giftCollapse == 0)
                        .position(x: orderedGiftX, y: 19)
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
        chipOvershoot(progress, from: start)
    }

    private func sample(_ values: [CGFloat]) -> CGFloat {
        let position = min(max(progress, 0), 1) * CGFloat(values.count - 1)
        let index = min(Int(position), values.count - 2)
        let fraction = position - CGFloat(index)
        let eased = fraction * fraction * (3 - 2 * fraction)
        return values[index] + (values[index + 1] - values[index]) * eased
    }
}

private struct MessageReturnRowBounce: AnimatableModifier {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        // Ease into the overshoot and settle with zero velocity at both ends.
        let fraction = min(max((progress - 0.25) / 0.75, 0), 1)
        let displacement = 6 * pow(sin(.pi * fraction), 2)
        return content.offset(x: displacement)
    }
}

private func chipOvershoot(_ progress: CGFloat, from start: CGFloat) -> CGFloat {
    let fraction = min(max((progress - start) / (1 - start), 0), 1)
    return sin(.pi * fraction) * pow(1 - fraction, 2)
}

/// The capsule and its curved bridge form one opaque surface. During pinching,
/// the attachment points approach the circles' equators along with the waist.
private struct ReturningMessageBubble: View, Animatable {
    var progress: CGFloat

    private static let overshootDistance: CGFloat = 12

    private static func growth(at progress: CGFloat) -> CGFloat {
        let fraction = min(max(progress / 0.7, 0), 1)
        return fraction * fraction * (3 - 2 * fraction)
    }

    static func trailingEdgeProgress(at progress: CGFloat) -> CGFloat {
        growth(at: progress) + overshootDistance / 128 * chipOvershoot(progress, from: 0.7)
    }

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let growth = Self.growth(at: progress)
        let overshoot = Self.overshootDistance * chipOvershoot(progress, from: 0.7)
        let width = 38 + 78 * growth
        let leading = -19 + 50 * growth
        let neck = 38 * max(0, 1 - progress / 0.65)
        let labelOpacity = min(max((progress - 0.58) / 0.12, 0), 1)

        TransferInstallmentBubble(plusCenterX: -leading, neckThickness: neck,
                                  pinch: min(max((progress - 0.53) / 0.12, 0), 1))
            .fill(TransferStyle.chipSurface)
            .overlay {
                Text("Сообщение")
                    .font(.system(size: 15, weight: .semibold))
                    .fixedSize()
                    .opacity(labelOpacity)
            }
            .frame(width: width, height: 38)
            // The regular message slot starts 31 points from the plus center.
            .offset(x: leading + width / 2 - 89 + overshoot)
            .frame(width: 116, height: 38)
    }
}

private struct TransferInstallmentBubble: Shape {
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

private enum TransferStyle {
    static let text = Color("PhoneTransfer-text-primary")
    static let secondary = Color("PhoneTransfer-text-secondary")
    static let neutral = Color("PhoneTransfer-background-neutral-1")
    // Flatten the translucent chip token over the white screen so the bubble
    // and plus don't darken where their silhouettes overlap.
    static let chipSurface: Color = {
        let color = UIColor(named: "PhoneTransfer-background-neutral-1") ?? .secondarySystemBackground
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return Color(uiColor: UIColor(red: 1 + (red - 1) * alpha,
                                      green: 1 + (green - 1) * alpha,
                                      blue: 1 + (blue - 1) * alpha,
                                      alpha: 1))
    }()
    static let card = Color("PhoneTransfer-background-neutral-1-on-base")
    static let blue = Color("PhoneTransfer-background-accent-2")
    static let yellow = Color("PhoneTransfer-background-accent-1")
}

#Preview { NavigationStack { PhoneNumberTransferView() } }
