import SwiftUI

/// Shared only by unfinished experiments. Replace it with local UI as you explore.
struct ExperimentPlaceholder: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(message)
            Text("Ready to experiment.")
        }
    }
}

#Preview {
    ExperimentPlaceholder(
        title: "New experiment",
        systemImage: "sparkles",
        message: "A space to explore an idea."
    )
}
