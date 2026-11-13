import SwiftUI

struct PhoneTransferCalculatorPostcardPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previewCard: String?
    @State private var previewVisible = false
    @State private var category = "Все"
    var select: (String) -> Void

    private let categories = ["Все", "Спасибо", "С праздником", "Для настроения"]
    // Local gallery content for this experiment, in Figma's reading order.
    private let postcardCategories = [
        "С праздником", "Для настроения", "Спасибо", "С праздником",
        "Спасибо", "Для настроения", "С праздником", "Для настроения",
        "Спасибо", "Для настроения"
    ]

    var body: some View {
        ZStack {
            gallery
                .blur(radius: previewVisible ? 15 : 0)
                .allowsHitTesting(previewCard == nil)
                .accessibilityHidden(previewCard != nil)
            if let previewCard {
                preview(for: previewCard)
                    .transition(.identity)
                    .zIndex(1)
            }
        }
        .foregroundStyle(Color(white: 0.2))
        .background(.white)
        .preferredColorScheme(.light)
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(32)
        .interactiveDismissDisabled(previewCard != nil)
    }

    private var gallery: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("Выбрать открытку")
                    .font(.system(size: 17, weight: .semibold))
                    .tracking(-0.41)
                HStack {
                    Button(role: .cancel) { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .medium))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.regular)
                    .frame(width: 44, height: 44)
                    .accessibilityLabel("Закрыть выбор открытки")
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 10)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.self) { item in
                        Button { category = item } label: {
                            Text(item)
                                .font(.system(size: 13, weight: .semibold))
                                .tracking(-0.08)
                                .padding(.horizontal, 11)
                                .frame(height: 30)
                                .foregroundStyle(category == item ? .white : Color(white: 0.2))
                                .background(category == item ? Color("PhoneTransferCalculator-PhoneTransfer-background-accent-2") : Color("PhoneTransferCalculator-PhoneTransfer-background-neutral-1"), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(category == item ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.vertical, 8)

            GeometryReader { geometry in
                let cardWidth = (geometry.size.width - 44) / 2
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                        ForEach(0..<postcardCategories.count, id: \.self) { index in
                            if category == "Все" || postcardCategories[index] == category {
                                Button {
                                    previewCard = "PhoneTransferCalculator-PhoneTransfer-postcard-\(index + 1)"
                                } label: {
                                    Image("PhoneTransferCalculator-PhoneTransfer-postcard-\(index + 1)")
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: cardWidth, height: cardWidth * 287 / 165)
                                        .clipShape(RoundedRectangle(cornerRadius: 20))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Открытка \(index + 1), \(postcardCategories[index])")
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private func preview(for card: String) -> some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width - 64, (geometry.size.height - 180) * 311 / 552)
            ZStack {
                Color.white.opacity(previewVisible ? 0.8 : 0)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { closePreview() }

                Image(card)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: width * 552 / 311)
                    .clipShape(RoundedRectangle(cornerRadius: 43))
                    .scaleEffect(reduceMotion ? 1 : (previewVisible ? 1 : 0.7))
                    .opacity(previewVisible ? 1 : 0)
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2 - 16)
                    .accessibilityLabel("Предпросмотр открытки")

                VStack {
                    HStack {
                        Button(role: .cancel) { closePreview() } label: {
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
                    Button {
                        select(card)
                        dismiss()
                    } label: {
                        Text("Добавить открытку")
                            .font(.system(size: 17))
                            .tracking(-0.41)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color("PhoneTransferCalculator-PhoneTransfer-background-accent-1"), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 24)
                .opacity(previewVisible ? 1 : 0)
            }
            .allowsHitTesting(previewVisible)
        }
        .onAppear {
            withAnimation(.easeOut(duration: reduceMotion ? 0.2 : 0.4)) {
                previewVisible = true
            }
        }
    }

    private func closePreview() {
        withAnimation(.easeInOut(duration: 0.25), completionCriteria: .removed) {
            previewVisible = false
        } completion: {
            previewCard = nil
        }
    }
}
