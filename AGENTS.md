# Repository Guidelines

## Project Purpose

This repository is a long-term SwiftUI playground for UI and interaction experiments.

The application contains independent experiments grouped by product/project. It should remain simple and manageable as it grows to 50–100 experiments.

This is an experimentation playground, not a production application. Prioritize iteration speed, clarity, and easy modification over production-level architecture.

## Technology

* Platform: iOS
* Language: Swift
* UI framework: SwiftUI
* Development environment: Xcode
* Prefer native Apple frameworks.
* Avoid third-party dependencies unless explicitly requested or clearly necessary.

## Project Structure

Keep the structure simple.

Suggested organization inside the application source folder:

* `Home/` — experiment picker and navigation.
* `Projects/` — experiments grouped by product/project.
* `Components/` — UI components reused by multiple experiments.
* `ExperimentRegistry.swift` — central list of available experiments.
* `Assets.xcassets` — shared application assets.

Experiments should be grouped like this:

`Projects/<Project>/<Experiment>/`

For very small experiments consisting of a single file, a separate experiment folder is not required.

Example:

`Projects/Transfers/ContextualHelpers.swift`

If an experiment grows to multiple files, move it into its own folder:

`Projects/Transfers/ContextualHelpers/`

Keep experiment-specific views, components, state, mock data, and assets inside that experiment.

## Architecture Principles

* Every experiment must be isolated.
* Experiments must never depend directly on other experiments.
* Shared UI used by multiple experiments belongs in `Components/`.
* Experiment-specific UI should stay inside the experiment.
* Every experiment must be accessible from the main experiment picker.
* Every experiment must be registered in `ExperimentRegistry`.
* Adding a new experiment should require minimal changes outside its own files.
* Do not restructure existing experiments unless explicitly requested.
* Avoid premature abstractions.
* Do not create shared components until they are genuinely reused.

## Experiment Registry

Each experiment definition should include:

* stable unique `id`
* `title`
* project/category identifier
* optional `description`
* destination SwiftUI view or view factory

Use stable IDs such as:

`transfers.contextual-helpers`

or:

`finance-health.dashboard`

The registry should be the single source of truth used by the home screen to display available experiments.

Do not maintain separate duplicate navigation lists.

## UI Guidelines

* Prefer native SwiftUI solutions.
* Keep screens easy to modify.
* Keep experiment code easy to understand.
* Prefer direct implementations over unnecessary architectural layers.
* Use mock data freely when appropriate.
* Do not build production networking, persistence, analytics, or backend infrastructure unless explicitly requested.
* Preserve existing visual behavior when modifying unrelated parts of the project.

## Code Changes

* Make the smallest reasonable change needed for the requested task.
* Do not refactor unrelated code.
* Do not rename or move unrelated files.
* Do not modify other experiments unless necessary.
* Explain significant architectural changes before making them when possible.
* Fix build errors introduced by your changes before finishing.

## Build and Validation

After any changes:

* Build the Xcode project.
* Run the relevant experiment in an iOS Simulator when practical.
* Use a connected iPhone when the experiment requires device-specific behavior, sensors, Metal performance validation, or other hardware-dependent functionality.
* Check that navigation to the experiment works.
* Check that existing experiments still build.

For visual changes, verify the relevant screen at a representative iPhone size.

Briefly summarize what changed and any issues that remain.

## Swift Style

Follow standard Swift and SwiftUI conventions.

Use descriptive type and variable names.

Prefer small SwiftUI views where splitting improves readability, but avoid unnecessary fragmentation.

Keep implementation details private when they are not needed outside the experiment.

Use `Preview` / SwiftUI preview support when it meaningfully speeds up visual iteration.

## State and Side Effects

Keep experiment state local whenever possible.

Experiments must not share mutable state unless explicitly required.

Clean up timers, animations, observers, tasks, Metal resources, or other active effects when leaving an experiment.

Namespace persisted values by experiment ID if persistence is needed.

## Testing

This playground does not require production-level test coverage.

Prioritize validation of:

* application build
* experiment registry
* navigation
* important interactions
* behavior that is difficult to verify visually

Add automated tests when they provide clear value for a specific experiment.

## Git

Use concise imperative commit messages, for example:

`Add contextual helpers experiment`

or:

`Update experiment picker`

Avoid mixing unrelated experiment changes in the same commit when practical.
