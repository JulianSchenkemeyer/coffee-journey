# CoffeeCore Package

Move the business logic into a local Swift package, as proposed in [the package ADR](../decisions/0011-move-the-business-logic-into-a-package.md).

The steps are ordered so that the app builds and works after each one. Make each step its own commit, so a problem can be traced and reverted. No step changes the schema or what the app does.

Each step ends with how to verify it. **Judgement** marks what no build, test or script can decide.

## What the rehearsal showed

The whole move was tried once in a copy of the project (`371204b`). It was done in one go, so the states between the steps below were not built separately.

| Check | Result |
| --- | --- |
| Business logic tests in the package | All 198 pass, on macOS (about 0.6 s plus build time) and on an iOS 27.3 simulator |
| Tests that stay with the app | All 11 pass |
| Debug and Release build of the app | Both succeed |
| Installing the split app over the current one, with sample data | All records are kept (15 coffees, 358 brews, 24 recipes) and the shelf shows them |
| Previews | They compile, but were not rendered |
| Real store, real device | Not tested |

The upgrade check compared only the number of records, not their values. Step 8 compares both.

## Overview

| Step | Result | Size |
| --- | --- | --- |
| 0. Prepare | Decision made, clean starting point | Small |
| 1. Untangle | No lower layer needs SwiftUI | Small |
| 2. Create the package | An empty package is linked to the app | Small |
| 3. Move the logic and its tests | Business logic is its own module | Large: about 85 files moved |
| 4. Move the sample data | Preview data has its own module | Medium |
| 5. Restrict the setters | Views can no longer change models | Small: 69 properties |
| 6. Narrow the public parts | The app sees only what it needs | Medium, optional |
| 7. Update the docs | Docs and ADR match the code | Small |
| 8. Check and release | Safe on the real data | Small |

## Step 0: Prepare

- [x] Accept the ADR, or change it first.
- [x] Merge or pause other open work. Step 3 moves most files outside the views, so parallel branches would conflict.
- [x] Export the store from the device and keep the copy. It is needed in step 8.
- [x] Run all tests and note the number: 209 on `371204b`.

**Verify:** a copy of the exported store opens and has the expected coffees and brews. All tests pass.

**Judgement:** whether the ADR is the right decision.

**Outcome:** the decision is final, and there is a backup and a number to compare with.

## Step 1: Untangle the layers

Still inside the app target.

- [x] Move the four `EnvironmentValues` extensions from `BrewUseCases.swift`, `CoffeeUseCases.swift`, `EquipmentUseCases.swift` and `RecipeUseCases.swift` into a new `Presentation/UseCaseEnvironment.swift`.
- [x] Remove `import SwiftUI` from these four files and from `UseCases.swift`.
- [x] Move `PresentableError.swift` from `Presentation/` to `Models/`.
- [x] Move `previewCoffee(recipeCount:)` from `CoffeeDetailsView.swift` to `PreviewContent/`. It is the only preview code in a view that writes to a model.

**Verify:** all tests pass, and `grep -rl "import SwiftUI" Models Persistence UseCases` finds nothing. The search does not find uses of other app types. Step 3 proves that, when the package compiles without the app.

**Outcome:** the business logic no longer depends on SwiftUI. This is useful even if the split stops here.

## Step 2: Create the package

- [x] Create `coffee-journey/CoffeeCore` with the library target `CoffeeCore`, the test target `CoffeeCoreTests` and a placeholder in each. Step 3 replaces them.
- [x] Set the platforms to iOS 27.3 and macOS 27. macOS is only there for fast tests.
- [x] Repeat the Swift settings of the app, because a package does not inherit them:

  ```swift
  let settings: [SwiftSetting] = [
      .defaultIsolation(MainActor.self),
      .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
      .enableUpcomingFeature("InferIsolatedConformances"),
      .enableUpcomingFeature("MemberImportVisibility"),
  ]
  ```

- [x] Add the `CoffeeCore` folder to the project and link the library to the app target. Don't add it as a package dependency: Xcode then hides its tests from the schemes and test plans of the app.

**Verify:** the app builds with `import CoffeeCore` in one file. The placeholder test crashes if the main actor is not the default isolation.

**Outcome:** the package is linked, so step 3 only has to deal with code.

## Step 3: Move the logic and its tests

This is the biggest step. The models, persistence and use cases depend on each other, so they move together.

- [x] Delete `Placeholder.swift` and `PlaceholderTests.swift`.
- [x] Move with `git mv`, so the history stays readable:

  | From the app | To `CoffeeCore/Sources/CoffeeCore` |
  | --- | --- |
  | `Models/`, `Persistence/`, `UseCases/` | Same folders |
  | `CoffeeConstants.swift`, `RecipeConstants.swift` | `Constants/` (`CJSymbol.swift` stays in the app) |
  | `Date+Extension.swift`, `Double+Extension.swift` | `Extensions/` |

- [x] Move the tests in `Models`, `Persistence`, `Projections` and `UseCases` to `CoffeeCoreTests`, and change their import to `@testable import CoffeeCore`. The tests in `Presentation` stay and additionally import `CoffeeCore`.
- [x] Make everything the app uses `public`, and leave the rest internal, such as the repositories and the single use cases. Leave `SchemaV1` to `SchemaV5`, the migration plan and `ContainerFactory.open` internal. In `SchemaV6`, use plain `public var` for now.
- [x] Write public initializers for structs the app or the sample data creates. These are the requests, drafts and use case bundles the app creates, `GrinderOptions`, `MaintenanceStepData`, `RecipeRangeExpansion`, `BrewSummary` and `StoreBackup`.
- [x] Add `import CoffeeCore` to the app files that use it.
- [x] Add `CoffeeCore/check.sh`. The compiler stops the package from using the app's own code, but not from importing SwiftUI:

  ```sh
  #!/bin/sh
  # Fails if the package uses the UI or lets the app change a model.
  cd "$(dirname "$0")/Sources" || exit 1
  failed=0

  if grep -rnE '^[^/]*import (SwiftUI|UIKit)' .; then
      echo "error: the package must not import a UI framework"
      failed=1
  fi

  exit $failed
  ```

**Watch out:**

- **Misleading errors:** a missing public initializer can show up as an unrelated SwiftUI error. In the rehearsal, the missing one of `BrewSummary` was reported as a wrong closure on `Form`.
- **Tests that silently stop running:** the moved tests run with the app scheme only if `coffee-journey.xctestplan` contains `CoffeeCoreTests`. Check the number of tests after every change to the project or the test plan.

**Verify:** the app scheme runs all tests, and their number is the one from step 0:

```sh
# in coffee-journey/
xcodebuild test -scheme coffee-journey -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

While working on the business logic, `swift test` in `coffee-journey/CoffeeCore` runs only its tests, without a simulator.

Also:

- `sh CoffeeCore/check.sh` succeeds.
- The Release build succeeds.
- After installing the new app over the old one in a simulator with sample data, the store has the same contents. Compare it as in step 8.

Behaviour that no test covers can still have changed. The check on the device in step 8 is the last chance to notice.

**Outcome:** the business logic is its own module. It cannot use the views or routers of the app, the script catches an import of SwiftUI, and its tests run without a simulator.

## Step 4: Move the sample data

- [x] Add the target and library `CoffeeSampleData` to the package and link the library to the app target. Keep `CoffeeCore` as a folder in the project, as in step 2.
- [x] Move the mocks, `DateHelper`, `SampleDataFactoryV2`, `SampleDataSeeder` and `previewCoffee` there, and make them `public`. Keep the `#if DEBUG`.
- [x] Leave `PreviewUsecaseEnvironment.swift` in the app, because it uses the router and the sheet coordinator.
- [x] Import `CoffeeSampleData` inside `#if DEBUG` in the views whose previews use it.

**Verify:** Debug and Release build, and the `coffee-journey Data seeded` scheme fills an empty store. The app scheme still runs all 209 tests: a second library changes the schemes of the package. Step 5 proves that no code in the app still changes a model.

**Judgement:** whether the previews still look right.

**Outcome:** everything that writes to models is in the package, which step 5 relies on.

## Step 5: Restrict the setters

- [x] Change the 69 stored properties of the `SchemaV6` models and `GrinderOptions` from `public var` to `public internal(set) var`. The first version used `package(set)`, which made the release build crash at launch. The [ADR](../decisions/0011-move-the-business-logic-into-a-package.md) explains why.
- [x] Import `CoffeeCore` with `@testable` inside `#if DEBUG` in the sample data files that set properties.
- [x] Add `QueryKeyPathTests` to the app tests. It fails if SwiftData could not find a property that a view queries.
- [x] Extend `check.sh` before its last line. It checks the newest schema, so a later version with a public setter is noticed too:

  ```sh
  schema=$(ls CoffeeCore/Persistence/Schema/SchemaV*.swift | sort -V | tail -1)
  [ -f "$schema" ] || { echo "error: no schema found"; exit 1; }
  if grep -nE '^[^/]*public (package\(set\) )?var ' "$schema" | grep -v '{'; then
      echo "error: stored properties in $schema need 'public internal(set) var'"
      failed=1
  fi
  ```

**Verify:** everything builds, all tests pass and `check.sh` succeeds. The Release build also starts in a simulator and shows the shelf: building it is not enough. Then write `coffee.amountLeft = 9` in a view: it must not compile. Remove it again.

**Outcome:** the compiler enforces the write rule of [ADR 0002](../decisions/0002-read-with-query-write-through-use-cases.md). Inserting and deleting through the `ModelContext` remains possible and stays a convention.

## Step 6: Narrow the public parts (optional)

The rehearsal made nearly everything public. Step 3 was more careful and already left the repositories and the single use cases internal, so only the check and a search for unused `public` declarations remain.

- [x] Make the repositories, the transaction, the persistence context and the single use case structs internal. Views need only the bundles, such as `BrewUseCases`.
- [x] Keep `UseCaseFactory.makeAll` and `ContainerFactory.openDefault` and `createInMemory` public.
- [x] Remove `public` where the app does not need it.

**Verify:** all builds and tests as in step 3. Then use `SwiftDataCoffeeRepository` in a view: it must not compile. Remove it again.

**Outcome:** views cannot go around the use cases by using a repository.

## Step 7: Update the docs

- [x] `docs/architecture.md`: modules, folder table, the steps for a new schema version (now with access modifiers and `check.sh`), why `CoffeeCore` is a folder in the project and not a package dependency, and how to run the tests.
- [x] Links to moved files in `docs/tasks/` and `docs/code-review.md`.
- [x] ADR: set it to Accepted.
- [x] ADR: just before merging, replace `NNNN` with the next free number in the file name, the heading and the links in this plan and in `docs/architecture.md`, and add it to the table.

**Verify:** `grep -rn NNNN docs` finds only `docs/decisions/README.md`, the template and this step. Every relative link in `docs/` points to an existing file.

**Judgement:** whether the text describes the new structure correctly.

**Outcome:** the docs describe the new structure.

## Step 8: Check with real data and release

- [x] Open a copy of the real store with the new app in a simulator, without changing anything in the app.
- [x] Compare all values before and after. Keep the `-wal` and `-shm` files next to each store, because they can hold recent changes:

  ```sh
  dump() {
      for table in $(sqlite3 "$1" "select name from sqlite_master where type='table' and name like 'Z%' and name not like 'Z\_%' escape '\' order by name"); do
          echo "== $table"
          sqlite3 -header "$1" "select * from $table order by 1"
      done
  }
  dump before/default.store > before.txt
  dump after/default.store > after.txt
  diff -a before.txt after.txt
  ```

- [x] Install the new version on the device over the old one. Log a brew, delete it and open the stats.
- [ ] Release this without any other change.

**Verify:** `before.txt` lists all eight models, and `diff` prints nothing.

**Judgement:** whether the app behaves as before on the device.

**Outcome:** the split is in use and all existing data is unchanged. The [schema tasks](../tasks/schema-changes.md) can follow. A new `SchemaV7` then starts as a copy of `SchemaV6` that already has the right access modifiers.

## How to remove the debug flags from the previews

Done. Before, 40 files with previews needed `#if DEBUG`, because `CoffeeSampleData` was empty in release builds. Now its public functions and mocks always exist, so the previews compile in every configuration and the flags are only needed inside the package.

Previews get their data the same way as before:

- **`#Preview(traits: .sampleData)`:** `SampleDataModifier` in the app creates an in-memory store and fills it with `SampleDataFactoryV2.seedContext`. The preview reads from it with `@Query`.
- **A single mock such as `.Mock.espresso`:** the view imports `CoffeeSampleData` without a flag. No store is needed.

Only the content of the functions depends on the configuration:

```swift
public static func seedContext(_ context: ModelContext) throws {
#if DEBUG
    // create the sample data and insert it
#endif
}
```

In release builds, `seedContext` and `seedIfRequested` do nothing. The sample data comes from the real store, so it must not be part of the released app.

- [x] `SampleDataFactoryV2`: move the flags inside, around the functions that create the data and around the content of `seedContext`.
- [x] `SampleDataSeeder`: move the flag inside `seedIfRequested`.
- [x] Mocks and `DateHelper`: remove the flags around the files. Pass the equipment of `espressoEquipment` to the initializer instead of setting it afterwards.
- [x] `SampleDataFactoryV2` and `Coffee+PreviewMocks`: import `CoffeeCore` normally, and with `@testable` only inside `#if DEBUG`, because release builds don't support it. In `previewCoffee`, setting `lastUsed` needs the flag too.
- [x] App: remove the flags from the views, `PreviewUsecaseEnvironment.swift` and `coffee_journeyApp.swift`.
- [x] Update "Tests, previews and sample data" and the description of `CoffeeSampleData` in the [architecture overview](../architecture.md).

**Verify:** Debug and Release build, all tests pass, and the `coffee-journey Data seeded` scheme still fills an empty store. `grep -rn "#if DEBUG" coffee-journey` in `coffee-journey/` finds nothing. In the Release app, `strings -a coffee-journey.app/coffee-journey | grep Milchschokolade` finds nothing either. Search for a part of a long text: Swift can store texts of up to 15 bytes in the machine code, where `strings` doesn't find them.

Six flags are left, all in the package. The Release app started in a simulator and stayed empty with `-seedSampleData`.

**Judgement:** whether the previews still look right.

**Outcome:** a view needs no flag for its previews, and a forgotten one can no longer break the release build. The small mocks can leave traces in the released app, such as the tasting notes of a made-up coffee. New sample data that is used outside `seedContext` would end up there too.

## If something goes wrong

The stored format does not change, so going back is possible at any point: revert the commits and install the previous version. The rehearsal on macOS confirmed that the old code opens a store written by the new one. This no longer holds once a new schema version has been released.
