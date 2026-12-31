# 0011: Move the business logic into a package

- **Status:** Accepted
- **Date:** 2026-12-26

## Context

The business logic should be better separated from the UI. The folders already form layers, but everything is compiled as one app target, so nothing enforces them:

- A view can change a model directly. [ADR 0002](0002-read-with-query-write-through-use-cases.md) forbids this, but notes that we have to follow the rule ourselves.
- Lower layers can use upper ones. The errors in `Persistence/` and `UseCases/` conform to `PresentableError` from `Presentation/`, and the use case bundles import SwiftUI for their environment values.

Three things limit the choice:

- The domain models are the SwiftData classes themselves ([ADR 0005](0005-define-models-in-versioned-schemas.md)).
- Views read them with `@Query` ([ADR 0002](0002-read-with-query-write-through-use-cases.md)).
- Data that is already on a device has to stay readable.

## Decision

The business logic moves into one local Swift package, `CoffeeCore`. The UI stays in the app target.

| Module | Contents |
| --- | --- |
| `CoffeeCore` | Models with their requests, drafts and projections, persistence, use cases, input ranges and defaults, `PresentableError` |
| `CoffeeSampleData`, a second target in the same package | Sample data for previews and for seeding the store |
| App target | Views, presentation, SF Symbol names, assets, environment values, preview setup |

- **Dependencies:** the app uses the package, never the other way round. `CoffeeCore` does not import SwiftUI.
- **Persistence:** it is part of `CoffeeCore`. Views still read with `@Query` and write through use cases, so ADR 0002 stays in place.
- **Setters:** the stored properties of the current models are `public internal(set)`. The app can read them, but only `CoffeeCore` can change them. `CoffeeSampleData` gets access with `@testable import`, in debug builds only.
- **Schema versions:** `SchemaV6` gets these access modifiers although it is already in use. ADR 0005 forbids changing such a version so that it keeps describing the stored data. Access modifiers don't affect what is stored.
- **Platforms:** the package targets the same iOS version as the app ([ADR 0008](0008-target-the-newest-ios-release.md)). It also supports macOS, only so that its tests can run without a simulator.
- **Release:** the split is released on its own, before the next schema version. If a store then fails to open, the cause is clear.

## Alternatives considered

- **Keep one app target:** this needs no work, and the folders already keep the code tidy. The separation would remain a convention.
- **A separate package for the UI:** nothing else would use it. Many shared components need the domain types anyway, and the assets would have to move as well.
- **A separate package for persistence:** the logic works directly on the SwiftData classes. Separating the two would need a second set of models.
- **`public package(set)` for the setters:** this was the first choice, because it also gives `CoffeeSampleData` access. The release build then crashed at launch. SwiftData compares the key paths of the app with those of the package, and with `package(set)` the Swift compiler (6.4.4) creates different ones. Debug builds worked, so the tests didn't notice.
- **Hide SwiftData behind plain structs:** the UI would no longer depend on SwiftData, but we would need mapping code and a replacement for `@Query`. This contradicts ADR 0002.
- **One package per feature:** the routers and sheets connect all features, so this would add work without much benefit at the current size.

## Consequences

- The compiler stops views from changing the properties of a model, and the business logic from using the app's views and presentation code.
- The compiler does not stop the package from importing SwiftUI, or a new schema version from having public or `package(set)` setters. A test in the package reads the source files and checks both. It is skipped on a device, which can't read them.
- A test in the app compares the key paths of some queried properties with those of the models. It shows that `internal(set)` still works with a new compiler. Its list doesn't have to be complete, because the test in the package checks the setters of every property.
- Views can't create a `Coffee`, `Equipment`, `Brew`, `Refill`, `MaintenanceTemplate` or `MaintenanceInstance`, because their initializers are `package`. They can still create and insert the other models, whose initializers are public, and delete any model through the `ModelContext`. That part of ADR 0002 remains a convention.
- The tests of the business logic can run on macOS without a simulator. They don't replace a check on iOS, because the two systems can behave differently.
- A widget or another app could reuse the logic. It would also need access to the store, which this decision does not cover.
- Everything the app uses has to be `public`, and a public struct needs a written initializer if the app creates it. This also applies to future schema versions.
- The package does not inherit the build settings of the app. The Swift settings, such as the main actor as default isolation, have to be kept the same in both places.
- Preview code in the app cannot change models anymore. Such sample data has to move to `CoffeeSampleData`.
- The module name of the model classes changes. In a trial on macOS, stores written before and after the move opened in both directions without a migration, and a `SchemaV5` store still migrated. In an iOS simulator, the split app kept all sample data when installed over the current one. Before the release, this has to be repeated with a copy of the real store.
