import SwiftUI

struct ExperimentPickerView: View {
    var body: some View {
        NavigationStack {
            List {
                ForEach(ExperimentRegistry.projects, id: \.id) { project in
                    Section(project.title) {
                        ForEach(ExperimentRegistry.experiments(in: project)) { experiment in
                            NavigationLink {
                                experiment.destination()
                                    .navigationTitle(experiment.title)
                                    .navigationBarTitleDisplayMode(.inline)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(experiment.title)
                                        .font(.headline)
                                    if let description = experiment.description {
                                        Text(description)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .accessibilityIdentifier(experiment.id)
                        }
                    }
                }
            }
            .navigationTitle("Playground")
        }
    }
}

#Preview {
    ExperimentPickerView()
}
