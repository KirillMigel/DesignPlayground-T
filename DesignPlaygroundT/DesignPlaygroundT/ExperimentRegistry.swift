import SwiftUI

struct ExperimentProject: Hashable {
    let id: String
    let title: String

    static let transfers = ExperimentProject(id: "transfers", title: "Transfers")
    static let financeHealth = ExperimentProject(id: "finance-health", title: "Finance Health")
    static let experiments = ExperimentProject(id: "experiments", title: "Experiments")
}

struct Experiment: Identifiable {
    let id: String
    let title: String
    let project: ExperimentProject
    let description: String?
    let destination: () -> AnyView

    init<Destination: View>(
        id: String,
        title: String,
        project: ExperimentProject,
        description: String? = nil,
        @ViewBuilder destination: @escaping () -> Destination
    ) {
        self.id = id
        self.title = title
        self.project = project
        self.description = description
        self.destination = { AnyView(destination()) }
    }
}

enum ExperimentRegistry {
    // Add an entry here to make a new experiment appear on the home screen.
    // View factories keep experiment state inside each destination.
    static let experiments: [Experiment] = [
        Experiment(
            id: "transfers.phone-number-transfer",
            title: "Редизайн целевое",
            project: .transfers,
            description: "Banking home and modal phone transfer with animated amount input."
        ) { TransferHomeView() },
        Experiment(
            id: "experiments.phone-transfer-mvp",
            title: "Редизайн MVP",
            project: .transfers,
            description: "Эксперимент с чипами в переводе по номеру телефона."
        ) { PhoneTransferMVPHomeView() },
        Experiment(
            id: "experiments.phone-transfer-calculator",
            title: "Phone transfer — Calculator",
            project: .transfers,
            description: "Isolated baseline copy of the phone number transfer flow."
        ) { PhoneTransferCalculatorHomeView() }
    ]

    // Preserve registry order without a second project or navigation list.
    static var projects: [ExperimentProject] {
        experiments.reduce(into: []) { projects, experiment in
            if !projects.contains(where: { $0.id == experiment.project.id }) {
                projects.append(experiment.project)
            }
        }
    }

    static func experiments(in project: ExperimentProject) -> [Experiment] {
        experiments.filter { $0.project.id == project.id }
    }
}
