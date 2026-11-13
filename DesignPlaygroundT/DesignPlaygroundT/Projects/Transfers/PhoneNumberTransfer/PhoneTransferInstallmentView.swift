import SwiftUI

// Fixed demonstration offers from Figma, not a financial calculation.
enum PhoneTransferInstallmentPlan: Int, CaseIterable, Identifiable {
    case threeMonths = 3, twentyFourMonths = 24, sixMonths = 6, nineMonths = 9, twelveMonths = 12

    var id: Int { rawValue }

    var chipTitle: String {
        let payment: String
        switch self {
        case .threeMonths: payment = "8 266"
        case .twentyFourMonths: payment = "1 010"
        case .sixMonths: payment = "4 109"
        case .nineMonths: payment = "2 748"
        case .twelveMonths: payment = "2 039"
        }
        return "В рассрочку на \(rawValue) мес по \(payment) ₽"
    }

    var title: String {
        switch self {
        case .threeMonths: "3 платежа по 8 266 ₽"
        case .twentyFourMonths: "24 платежа по 1 010 ₽"
        case .sixMonths: "6 платежей по 4 109 ₽"
        case .nineMonths: "9 платежей по 2 748 ₽"
        case .twelveMonths: "12 платежей по 2 039 ₽"
        }
    }

    var subtitle: String {
        switch self {
        case .threeMonths: "Включая доплату 266 ₽/мес"
        case .twentyFourMonths: "Включая доплату 10 ₽/мес"
        case .sixMonths: "Включая доплату 109 ₽/мес"
        case .nineMonths: "Доплата 81 ₽/мес включена в платежи"
        case .twelveMonths: "Доплата 39 ₽/мес включена в платежи"
        }
    }

    var badge: String? {
        switch self {
        case .threeMonths: "Выгодно"
        case .twentyFourMonths: "Маленький платеж"
        default: nil
        }
    }
}

struct PhoneTransferInstallmentView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: PhoneTransferInstallmentPlan
    @State private var draftSelection: PhoneTransferInstallmentPlan
    @State private var showsTermsNotice = false
    private var onConfirm: () -> Void

    private let primary = Color("PhoneTransfer-text-primary")
    private let secondary = Color("PhoneTransfer-text-secondary")
    private let blue = Color("PhoneTransfer-background-accent-2")

    init(selection: Binding<PhoneTransferInstallmentPlan>, onConfirm: @escaping () -> Void = {}) {
        _selection = selection
        _draftSelection = State(initialValue: selection.wrappedValue)
        self.onConfirm = onConfirm
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Рассрочка\nпо кредитке")
                            .font(.system(size: 30, weight: .bold))
                            .tracking(0.36)
                        Text("Получателю придет сразу 50 000 ₽,\nвы вернете на кредитку частями в течение удобного срока")
                            .font(.body)
                            .foregroundStyle(secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 24)

                    account
                        .padding(.bottom, 28)

                    LazyVStack(spacing: 20) {
                        ForEach(PhoneTransferInstallmentPlan.allCases) { plan in
                            offer(plan)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) { confirmation }
            .background(Color(.systemBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Закрыть") { dismiss() }
                        .font(.body)
                        .foregroundStyle(blue)
                        .padding(.leading, -20)
                        .accessibilityIdentifier("installment-close")
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
        .foregroundStyle(primary)
        .preferredColorScheme(.light)
        .alert("Условия рассрочки", isPresented: $showsTermsNotice) {
            Button("Понятно", role: .cancel) { }
        } message: {
            Text("Это демонстрационный экран. Оформление рассрочки в прототипе не выполняется.")
        }
    }

    private var account: some View {
        HStack(spacing: 16) {
            Image("Installment-card")
                .resizable()
                .frame(width: 57, height: 38)
                .overlay(alignment: .bottomLeading) {
                    Text("4572")
                        .font(.system(size: 10.556, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.leading, 4.2)
                        .padding(.bottom, 2)
                }
                .overlay(alignment: .bottomTrailing) {
                    Image("Installment-mir")
                        .resizable()
                        .frame(width: 15.83, height: 9.5)
                        .padding(.trailing, 4.2)
                        .padding(.bottom, 3.17)
                }
                .clipShape(.rect(cornerRadius: 6.33))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("100 000 ₽").font(.subheadline.weight(.semibold))
                Text("All Airlines").font(.footnote).foregroundStyle(secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("All Airlines, карта 4572, 100 000 рублей")
    }

    private func offer(_ plan: PhoneTransferInstallmentPlan) -> some View {
        Button { draftSelection = plan } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(plan.title).font(.headline)
                        Text(plan.subtitle)
                            .font(.footnote)
                            .foregroundStyle(secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    ZStack {
                        Image(draftSelection == plan ? "Installment-selected" : "Installment-unselected")
                            .resizable().frame(width: 22, height: 22)
                        if draftSelection == plan {
                            Image("Installment-check")
                                .renderingMode(.template)
                                .resizable().frame(width: 16, height: 16)
                                .foregroundStyle(.white)
                        }
                    }
                    .accessibilityHidden(true)
                }
                if let badge = plan.badge {
                    let color = plan == .threeMonths ? Color("Installment-positive") : blue
                    Text(badge)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(color)
                        .padding(.horizontal, plan == .threeMonths ? 10 : 8)
                        .frame(height: 20)
                        .background(color.opacity(0.16), in: Capsule())
                }
            }
            .padding(.leading, 20)
            .padding(.trailing, 16)
            .padding(.top, 16)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground), in: .rect(cornerRadius: 24))
            .shadow(color: .black.opacity(0.12), radius: 17, y: 6)
            .contentShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(draftSelection == plan ? .isSelected : [])
        .accessibilityIdentifier("installment-plan-\(plan.rawValue)")
    }

    private var confirmation: some View {
        VStack(spacing: 16) {
            Button {
                selection = draftSelection
                onConfirm()
                dismiss()
            } label: {
                Text("Выбрать")
                    .font(.body)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color("PhoneTransfer-background-accent-1"), in: .rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("installment-confirm")

            Button { showsTermsNotice = true } label: {
                VStack(spacing: 0) {
                    Text("Нажимая «Выбрать», вы соглашаетесь")
                    Text("с условиями рассрочки").underline()
                }
                .font(.footnote)
                .foregroundStyle(secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .top)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .background {
            LinearGradient(colors: [.white.opacity(0), .white, .white], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

#Preview {
    PhoneTransferInstallmentView(selection: .constant(.threeMonths))
}
