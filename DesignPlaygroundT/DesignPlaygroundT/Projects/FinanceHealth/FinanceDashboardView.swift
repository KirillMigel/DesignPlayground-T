import SwiftUI

struct FinanceDashboardView: View {
    var body: some View {
        ExperimentPlaceholder(
            title: "Dashboard",
            systemImage: "chart.bar",
            message: "Try layouts for balances, spending, and financial wellbeing."
        )
    }
}

#Preview {
    FinanceDashboardView()
}
