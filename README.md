# Design Playground

A native SwiftUI playground for independent UI experiments. Open
`DesignPlaygroundT/DesignPlaygroundT.xcodeproj` in Xcode, select the
`DesignPlaygroundT` scheme and an iPhone simulator, then Run (⌘R).

## Structure

Application source lives in `DesignPlaygroundT/DesignPlaygroundT/`:

- `Home/ExperimentPickerView.swift`: grouped experiment list and navigation.
- `ExperimentRegistry.swift`: project metadata and the single experiment list.
- `Projects/Transfers/`: five independent transfer placeholders.
- `Projects/FinanceHealth/`: dashboard placeholder.
- `Components/ExperimentPlaceholder.swift`: shared placeholder UI.

## Add an experiment

1. Create a SwiftUI view in `Projects/<Project>/`. Use a subfolder when the
   experiment needs multiple files. Keep its state and supporting code local.
2. Add an entry to `ExperimentRegistry.experiments`:

```swift
Experiment(
    id: "transfers.new-idea",
    title: "New idea",
    project: .transfers,
    description: "What this experiment explores."
) { NewIdeaView() }
```

For a new project, define an `ExperimentProject` with a stable ID and display
title, then use it in the entry. Groups and rows appear in registry order.
No separate route registration or picker change is needed. Xcode automatically
includes Swift files added inside the application source folder.

Experiments must not import or rely on one another. Move UI to `Components/`
only when multiple experiments reuse it. Destination factories are type-erased
at the registry boundary so each experiment can remain an ordinary SwiftUI view.

## Build

From the repository root:

```sh
xcodebuild -project DesignPlaygroundT/DesignPlaygroundT.xcodeproj \
  -scheme DesignPlaygroundT -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/DesignPlaygroundT-build \
  build CODE_SIGNING_ALLOWED=NO
```

The project currently targets iOS 26.2. Validate picker navigation and the
changed experiment in the simulator after significant changes.
