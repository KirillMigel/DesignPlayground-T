import SwiftUI

struct SuccessScreenAnimationView: View {
    var body: some View {
        ExperimentPlaceholder(
            title: "Success screen animation",
            systemImage: "checkmark.circle",
            message: "Try motion and feedback for a completed transfer."
        )
    }
}

#Preview {
    SuccessScreenAnimationView()
}
