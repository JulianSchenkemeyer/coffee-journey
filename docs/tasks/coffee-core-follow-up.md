# CoffeeCore follow-up tasks

Findings from a review of the split into the `CoffeeCore` package ([ADR 0011](../decisions/0011-move-the-business-logic-into-a-package.md)), done on 27 December 2026 at commit `178e04e`. The review found no bug introduced by the split. These tasks automate checks, close gaps and remove code.

## For whoever picks this up

**Before starting**

- Read `CLAUDE.md`, the [architecture page](../architecture.md) and the ADRs that a task names.
- The split is released on its own, without any other change (step 8 of the [plan](../plans/CoffeeCorePackage.md)). Merge these tasks only after that release. Until then, branch from `refactor/remove-preview-debug-flags`.
- No task changes a decision. Where a task mentions ADR 0011, only correct the facts in its consequences. If a decision has to change, stop and ask.
- Line numbers refer to `178e04e`. Search for the name if they no longer match.

**Decided, don't change**

- Stored model properties stay `public internal(set)`. With `package(set)`, the release build crashes at launch. `package` on an initializer is fine.
- `CoffeeCore` stays a folder in the Xcode project. As a package dependency, its tests disappear from the app scheme.
- `coffee-journey.xctestplan` is in use. Without it, no tests run with the app scheme.
- The data in `SampleDataFactoryV2` comes from a real store and must stay inside `#if DEBUG`.

**Checks after every task**

Run these in `coffee-journey/`. Any iOS 27.3 simulator works.

```sh
# All tests: 210 at the start (12 app, 198 package). The number must not go down.
xcodebuild test -scheme coffee-journey -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
# The release build has to succeed as well.
xcodebuild build -scheme coffee-journey -configuration Release -destination 'generic/platform=iOS Simulator'
```

Also run the tests in a release build once per group, because the crash above doesn't show in a debug build. This starts the app, but only covers the first screen, with the data that is in that simulator (task 1.2).

```sh
xcodebuild test -scheme coffee-journey -configuration Release ENABLE_TESTABILITY=YES \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

**How sure a task is**

- **Tested:** a reviewer built it in a copy of the project. The task says if something was left out.
- **Not tried:** the problem is confirmed, but the solution is a proposal.

## Overview

Each group is one branch. Work through them in order.

| Group | Tasks | Effort | Changes what the app does |
| --- | --- | --- | --- |
| [1. Safety checks](#1-safety-checks) | 1.1 to 1.5 | S each | No |
| [2. Simpler interface](#2-simpler-interface-between-app-and-package) | 2.1 to 2.5 | S each | No |
| [3. Sample data and previews](#3-sample-data-and-previews) | 3.1 to 3.5 | S each | No, only previews and the seeded app |
| [4. Clean-up](#4-clean-up) | 4.1 to 4.4 | S each | No |
| [5. Equipment rules](#5-equipment-rules) | 5.1 | M | Yes, invalid equipment is rejected |
| [6. To decide](#6-to-decide-first) | 6.1, 6.2 | M each | No |

## 1. Safety checks

### 1.1: Replace `check.sh` with a test

**Effort S · Tested**

**Where:** `check.sh` (deleted by this task), [`QueryKeyPathTests.swift:19`](../../coffee-journey/coffee-journey-tests/Persistence/QueryKeyPathTests.swift#L19)

**Problem:** Nothing runs the script, so a new schema version with the wrong setters can go unnoticed. It also misses `import struct SwiftUI.Color` and other UI frameworks such as Charts.

- [x] Add `CoffeeCore/Tests/CoffeeCoreTests/SourceRulesTests.swift`, directly in that folder, because the path to the sources depends on it:

  ```swift
  import Foundation
  import Testing
  @testable import CoffeeCore

  /// Rules the compiler does not check. The tests read the source files, which a Mac and a simulator can do, but a device can't.
  @Suite(.enabled(if: FileManager.default.fileExists(atPath: #filePath)))
  struct SourceRulesTests {
      private let sources = URL(filePath: #filePath)
          .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
          .appending(path: "Sources")

      @Test func packageImportsNoUIFramework() throws {
          let allowed: Set<Substring> = ["CoffeeCore", "CoreData", "Foundation", "OSLog", "SwiftData"]
          let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
              .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
          try #require(!files.isEmpty)

          for file in files {
              let imports = try String(contentsOf: file, encoding: .utf8)
                  .matches(of: /(?m)^[^\/\n]*\bimport\s+(?:(?:struct|class|enum|protocol|typealias|func|let|var)\s+)?(\w+)/)
              for match in imports {
                  #expect(allowed.contains(match.1), "\(file.lastPathComponent)")
              }
          }
      }

      @Test func onlyThePackageCanChangeModels() throws {
          let schema = try #require(CoffeeJourneyMigrationPlan.schemas.last)
          let file = sources.appending(path: "CoffeeCore/Persistence/Schema/\(schema).swift")
          let properties = try String(contentsOf: file, encoding: .utf8)
              .split(separator: "\n")
              .filter { $0.contains(/^[^\/]*\bpublic\b.*\bvar\s/) && !$0.contains(/\bstatic\b/) }
          try #require(!properties.isEmpty)

          for property in properties {
              #expect(property.contains("public internal(set) var "))
          }
      }
  }
  ```

- [x] Delete `check.sh`.
- [x] Describe the test instead of the script in `architecture.md` (the `check.sh` bullet and step 2 of "To change a stored property") and in the consequences of ADR 0011. Leave the finished plan as it is.
- [x] Say in the comment of `QueryKeyPathTests` that `SourceRulesTests` checks every property, and that this test shows that `internal(set)` still works with a new compiler. Its list then no longer has to be complete, so correct that in ADR 0011 and `architecture.md` too.

**Done when:** the test run has 212 tests. Each of these makes one test fail, and is then reverted: a property in `SchemaV6` with `package(set)`, one with plain `public var`, and `import struct SwiftUI.Color` in a package file. `grep -rn "check.sh" docs` finds only the plan and this file.

### 1.2: Catch a crash of the release build with one command

**Effort S · Tested**

**Where:** [`architecture.md`, "Tests, previews and sample data"](../architecture.md#tests-previews-and-sample-data)

**Problem:** The release build has to be installed and started by hand. The app tests are hosted in the app, so running them in Release starts the Release app too.

- [x] Add this command to the "Release build" bullet. Keep the plain release build next to it, because `ENABLE_TESTABILITY` could hide a `@testable import` without its `#if DEBUG`:

  ```sh
  xcodebuild test -scheme coffee-journey -configuration Release ENABLE_TESTABILITY=YES \
    -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
  ```

- [x] Mention its limit: it only covers the first screen, with the data that is in that simulator.

**Done when:** the command succeeds. In a copy of the project with `package(set)` on the properties of `SchemaV6`, it fails with "Couldn't find \Coffee…".

### 1.3: Run all tests from the "Data seeded" scheme

**Effort S · Tested**

**Where:** `coffee-journey.xcodeproj/xcshareddata/xcschemes/coffee-journey Data seeded.xcscheme`, `TestAction`

**Problem:** The scheme lists only the app tests. ⌘U runs 12 tests and reports success, although 198 package tests are skipped.

- [x] Remove `shouldAutocreateTestPlan` and the `Testables` block from its `TestAction`, and reference the test plan as in `coffee-journey.xcscheme`:

  ```xml
  <TestPlans>
     <TestPlanReference
        reference = "container:coffee-journey.xctestplan"
        default = "YES">
     </TestPlanReference>
  </TestPlans>
  ```

**Done when:** `xcodebuild test -scheme "coffee-journey Data seeded"` runs as many tests as the main scheme, and running the scheme still fills an empty store.

### 1.4: Stop views from creating coffees and equipment

**Effort S · Tested, the Release app only with an empty store**

**Where:** `SchemaV6.swift`: [`Coffee`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L95), [`Equipment`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L142), [`MaintenanceTemplate`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L231), [`MaintenanceInstance`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L263)

**Problem:** These initializers are public, but neither the app nor its tests call them. A view could insert a coffee and skip the checks of the use case.

- [x] Change the four initializers to `package init`. Leave those of `Brew`, `Refill`, `Recipe`, `MaintenanceTemplateStep` and `GrinderOptions` public, because the app or its tests use them. (`Brew` and `Refill` followed in task 6.2.)
- [x] Say in ADR 0011 that views can't create these models anymore. Deleting through the `ModelContext` remains a convention.
- [x] Mention `package` initializers in step 2 of "To change a stored property" in `architecture.md`. ADR 0005 is not affected, because the stored data doesn't change.

**Done when:** `_ = Coffee(...)` with all arguments doesn't compile in a view, and is then removed. The Release app opens a store with sample data that a debug build created, and shows the shelf.

### 1.5: Raise the package to macOS 27.3

**Effort S · Tested**

**Where:** [`Package.swift:17`](../../coffee-journey/CoffeeCore/Package.swift#L17)

**Problem:** The package targets iOS 27.3 but macOS 27.0. An API that is new in 27.1 to 27.3 therefore compiles for the app and breaks `swift test`. [ADR 0008](../decisions/0008-target-the-newest-ios-release.md) wants new APIs to be usable without availability checks.

- [x] Change it to `.macOS("27.3")`, with a comment that it is raised together with iOS.

**Done when:** `swift test` in `CoffeeCore/` passes. The Mac needs macOS 27.3 for this.

## 2. Simpler interface between app and package

### 2.1: Bundle the use cases in one struct

**Effort S · Tested**

**Where:** [`UseCases.swift:16`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/UseCases.swift#L16), [`UseCaseEnvironment.swift`](../../coffee-journey/coffee-journey/Presentation/UseCaseEnvironment.swift), [`coffee_journeyApp.swift`](../../coffee-journey/coffee-journey/coffee_journeyApp.swift), [`PreviewUsecaseEnvironment.swift`](../../coffee-journey/coffee-journey/PreviewContent/PreviewUsecaseEnvironment.swift), the four `*UseCases.swift` files

**Problem:** The tuple of `makeAll` is written out again in `OpenStore`, and the four bundles are injected by hand in the app and in the previews. Forgetting one compiles and crashes when it is used. The four public initializers exist only so that the app can build its crashing defaults.

- [x] Return a `public struct UseCases` with `coffee`, `recipe`, `equipment` and `brew` from `makeAll`.
- [x] Give it `public static let notInjected`, which holds the defaults that call `fatalError`. Remove the public initializers of the four bundles.
- [x] Shorten the environment values. Keep them in the single file `UseCaseEnvironment.swift`:

  ```swift
  extension EnvironmentValues {
      @Entry var coffeeUseCases = UseCases.notInjected.coffee
      @Entry var recipeUseCases = UseCases.notInjected.recipe
      @Entry var equipmentUseCases = UseCases.notInjected.equipment
      @Entry var brewUseCases = UseCases.notInjected.brew
  }

  extension View {
      func useCases(_ useCases: UseCases) -> some View {
          environment(\.coffeeUseCases, useCases.coffee)
              .environment(\.recipeUseCases, useCases.recipe)
              .environment(\.equipmentUseCases, useCases.equipment)
              .environment(\.brewUseCases, useCases.brew)
      }
  }
  ```

- [x] Use `.useCases(_:)` in the app and in `SampleDataModifier`. Keep creating the bundles once in `OpenStore`, not in `body`.
- [x] Also inject a new `SweetSpotTracker()` in `SampleDataModifier`. All previews share the default one today.
- [x] Update the use case section of `architecture.md`. The closures stay `public var`, so [ADR 0003](../decisions/0003-inject-use-cases-as-closures.md) still holds and doesn't need a change.

**Done when:** `grep -rn "environment(\\\\.brewUseCases" coffee-journey` finds one place. Logging and deleting a brew works in the app.

### 2.2: Declare the error type for opening the store

**Effort S · Tested**

**Where:** [`ContainerFactory.swift:26`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/ContainerFactory.swift#L26), [`ContainerFactory.swift:66`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/ContainerFactory.swift#L66), [`StoreRecoveryView.swift`](../../coffee-journey/coffee-journey/Views/Recovery/StoreRecoveryView.swift), [`coffee_journeyApp.swift`](../../coffee-journey/coffee-journey/coffee_journeyApp.swift)

**Problem:** Only a comment promises that opening throws a `StoreOpeningError`. The recovery screen therefore casts the error three times and has fallbacks that can't be shown.

- [x] Declare `open` and `openDefault` as `throws(StoreOpeningError)`, and remove that sentence from the comment.
- [x] Use `Result<OpenStore, StoreOpeningError>` in the app, created with `Result { () throws(StoreOpeningError) in … }`.
- [x] Give `StoreRecoveryView` a `StoreOpeningError`, and remove the casts and fallbacks.

**Done when:** `grep -n "as?" coffee-journey/Views/Recovery/StoreRecoveryView.swift` finds nothing, `ContainerFactoryTests` pass and the previews of the recovery screen show the same texts as before.

### 2.3: Write the error description once

**Effort S · Tested**

**Where:** [`PresentableError.swift`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/PresentableError.swift) and the error enums that conform to it

**Problem:** `errorDescription` is written four times, always as `content.description`. `StoreOpeningError` has none, so its `localizedDescription` is a generic system text. The `title` helper on `PersistenceError` is unused.

- [x] Make the protocol `nonisolated` and add the property to an extension:

  ```swift
  public nonisolated protocol PresentableError: LocalizedError {
      var content: (title: String, description: String) { get }
  }

  extension PresentableError {
      public nonisolated var errorDescription: String? { content.description }
  }
  ```

- [x] Declare the error enums as `nonisolated enum`, and remove their own `errorDescription`, the `nonisolated` on their members and the `title` helper.

**Done when:** `grep -rn "var errorDescription" CoffeeCore/Sources` finds one place, and a new test checks the `localizedDescription` of a `StoreOpeningError`.

### 2.4: Hide the store files behind one property

**Effort S · Tested in debug builds**

**Where:** [`ContainerFactory.swift:18`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/ContainerFactory.swift#L18), [`StoreBackup.swift`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/StoreBackup.swift), [`coffee_journeyApp.swift:34`](../../coffee-journey/coffee-journey/coffee_journeyApp.swift#L34)

**Problem:** `StoreBackup` and `defaultConfiguration` are public only so that the app can list the files on the recovery screen.

- [x] Add `public static var storeFiles: [URL]` to `ContainerFactory` and use it in the app.
- [x] Make `StoreBackup` internal and `defaultConfiguration` private.

**Done when:** `grep -rn "StoreBackup\|defaultConfiguration" coffee-journey` finds nothing, and the recovery screen still offers the same files.

### 2.5: State the defaults of the drafts once

**Effort S · Tested in debug builds**

**Where:** [`CoffeeDraft.swift:9`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/DTOs/CoffeeDraft.swift#L9), [`RecipeDraft.swift`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/DTOs/RecipeDraft.swift)

**Problem:** Each default is written at the property and in the initializer. Only the one in the initializer counts, so changing the other does nothing.

- [x] Declare the properties without a value, such as `public var name: String`, and keep the defaults in the initializer.

**Done when:** no stored property in the two files has a value, and `FormDraftTests` pass.

## 3. Sample data and previews

### 3.1: Move the sample dates along with today

**Effort S · Tested on macOS**

**Where:** [`SampleDataFactoryV2.swift:27`](../../coffee-journey/CoffeeCore/Sources/CoffeeSampleData/SampleDataFactoryV2.swift#L27), [`StatsView.swift:159`](../../coffee-journey/coffee-journey/Views/Stats/StatsView.swift#L159)

**Problem:** The newest sample brew is from 15 November 2026. Stats opens with the last month, so the seeded app already shows no brews. From late February 2027, coffees also start to disappear from the shelf.

- [x] Shift every date by whole days, inside the existing `#if DEBUG`:

  ```swift
  private static func d(_ ref: Double) -> Date {
      Calendar.current.date(byAdding: .day, value: dayOffset, to: Date(timeIntervalSinceReferenceDate: ref))!
  }

  /// The days since the newest sample brew.
  private static let dayOffset = Calendar.current.dateComponents(
      [.day], from: Date(timeIntervalSinceReferenceDate: 816436199.904561), to: .now
  ).day ?? 0
  ```

- [x] Correct the comments that say the dates are reproduced exactly or lie further back than a month.
- [x] Give the "Empty" preview of `StatsView` a store without sample data. It is only empty because the data is old.

**Done when:** in a newly seeded app, Stats shows brews for week, month and year, no brew lies in the future, and the "Empty" preview is still empty. The seeded store still has 15 coffees, 358 brews and 24 recipes.

### 3.2: Remove the flags from the coffee mocks

**Effort S · Tested**

**Where:** [`Coffee+PreviewMocks.swift:3`](../../coffee-journey/CoffeeCore/Sources/CoffeeSampleData/Coffee+PreviewMocks.swift#L3), [`Coffee+PreviewMocks.swift:73`](../../coffee-journey/CoffeeCore/Sources/CoffeeSampleData/Coffee+PreviewMocks.swift#L73), [`RecipeModel.swift:38`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/RecipeModel.swift#L38)

**Problem:** Two of the six remaining `#if DEBUG` exist only because `previewCoffee` sets `lastUsed`.

- [x] Add a `package convenience init` to `Recipe` that also takes `lastUsed`, and use it in `previewCoffee`.
- [x] Remove both flags and the `@testable import` from the file.

**Done when:** `grep -rn "#if DEBUG" CoffeeCore/Sources` finds four places, and the recipes of the preview keep their order.

### 3.3: Generate the recipe previews from arguments

**Effort S · Tested, not rendered**

**Where:** [`CoffeeDetailsView.swift:195`](../../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L195)

**Problem:** Four previews differ only in the number of recipes.

- [x] Replace them with one:

  ```swift
  #Preview("Recipes", traits: .sampleData, arguments: [0, 1, 3, 5]) { recipeCount in
      NavigationStack {
          CoffeeDetailsView(coffee: .previewCoffee(recipeCount: recipeCount))
      }
  }
  ```

**Done when:** Xcode shows all four variants with the right number of recipes.

### 3.4: Give five previews their sample data

**Effort S · Not tried**

**Where:** [`BrewDrinkModalView.swift:206`](../../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L206), [`RefillBeansModalView.swift:84`](../../coffee-journey/coffee-journey/Views/Coffee/RefillBeansModalView.swift#L84), [`ConfirmEmptyingModalView.swift:64`](../../coffee-journey/coffee-journey/Views/Coffee/ConfirmEmptyingModalView.swift#L64), [`ConfirmCalibrationModalView.swift:95`](../../coffee-journey/coffee-journey/Views/Coffee/ConfirmCalibrationModalView.swift#L95), [`SearchResultsView.swift:46`](../../coffee-journey/coffee-journey/Views/Search/SearchResultsView.swift#L46)

**Problem:** They lack `.sampleData`. According to the code, confirming in the first four crashes, because no use cases are injected. The search has no store, so it never finds anything.

- [x] Add `traits: .sampleData`.
- [x] In the four sheets, use a coffee from the store with `@Previewable @Query` instead of a mock. A mock is shared and keeps its changes while the previews run.
- [x] Search for a term that exists in the sample data, such as "Apas".

**Done when:** confirming works in the four interactive previews, and the search preview shows results.

### 3.5: Speed up compiling the shelf

**Effort S · Tested in debug builds**

**Where:** [`CoffeeShelfView.swift:15`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfView.swift#L15), [`CoffeeShelfView.swift:25`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfView.swift#L25)

**Problem:** The two `@Query` expressions take about 1.8 s and 0.6 s to type-check, repeated in every compile batch of a clean build. `oneYearAgo` is also a `static var` that nothing changes.

- [x] Move both into typed constants and pass them to `@Query`:

  ```swift
  private static let inStock = FetchDescriptor<Coffee>(
      predicate: #Predicate { $0.amountLeft > 0 },
      sortBy: [SortDescriptor(\.lastRefill), SortDescriptor(\.amountLeft, order: .reverse)]
  )

  @Query(inStock) private var inStockCoffees: [Coffee]
  ```

- [x] Do the same for the emptied coffees, with the date as a local value. Keep it a `static let`: a computed property would create a new query each time the view is created.

**Done when:** a clean build with `OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -warn-long-expression-type-checking=500'` has no warning for the two queries. The shelf shows the same coffees in the same order, also in the release build, because this touches the queries that crashed before.

## 4. Clean-up

No behaviour changes. One commit is enough.

### 4.1: Remove unused mocks

**Effort S · Not tried**

**Where:** [`Recipe+PreviewMocks.swift`](../../coffee-journey/CoffeeCore/Sources/CoffeeSampleData/Recipe+PreviewMocks.swift)

**Problem:** `espressoEquipment`, `turbo`, `turboUsed`, `allNew`, `allUsed` and `all` are used nowhere, and are part of the released app.

- [x] Delete them.

**Done when:** `grep -rnE "turbo|allNew|allUsed|espressoEquipment" coffee-journey CoffeeCore/Sources` finds nothing, and both configurations build.

### 4.2: Move the date helpers out of the package

**Effort S · Tested in debug builds**

**Where:** `Date+Extension.swift` (deleted by this task)

**Problem:** The package publishes `oneYearAgo`, `oneWeekAgo` and `twoWeeksAgo` but doesn't use them. The last two are only used by the previews of `CoffeeDetailsHeaderView`.

- [x] Move `oneYearAgo` to the app. If task 3.5 made it unnecessary, delete it.
- [x] Use `DateHelper.daysAgo` in the previews and delete the other two.

**Done when:** the file is gone from the package and `swift test` passes.

### 4.3: Correct file names, comments and a misplaced type

**Effort S · Not tried**

- [x] Correct the file name in the header comment of these files. `EquipmentShelfView.swift` also has a second, pasted header.

  | File | Header says |
  | --- | --- |
  | `CJSymbol.swift` | `SymbolConstants.swift` |
  | `BrewHistoryView.swift` | `BrewsOverviewView.swift` |
  | `CoffeeDetailsView.swift` | `CoffeeDetails.swift` |
  | `ConfirmEmptyingModalView.swift` | `ConfirmEmptyingBeansModalView.swift` |
  | `EquipmentFormView.swift` | `AddEquipmentFormView.swift` |
  | `SearchResultsView.swift` | `SearchResults.swift` |
  | `BrewModel.swift` | `RecipeModel.swift` |
  | `ContainerFactory.swift` | `Container.swift` |
  | `CoffeeRepository.swift` | `CoffeeRepo.swift` |
  | `BrewRepositoryTests.swift` | `BrewRepositoryTest.swift` |
  | `CoffeeRepositoryTests.swift` | `CoffeeRepositoryTest.swift` |
  | `EquipmentRepositoryTests.swift` | `EquipmentRepository.swift` |

- [x] In `SwiftDataPersistenceContext.swift`, refer to `PersistenceTransaction.swift` instead of `SwiftDataPersistenceTransaction.swift`.
- [x] Move `RoastCategory` from `CreateCoffeeRequest.swift` to `CoffeeModel.swift`.

**Done when:** this prints nothing in `coffee-journey/`:

```sh
find . -name '*.swift' -not -path '*/.build/*' | while read -r f; do
    h=$(sed -n 2p "$f" | sed 's#^// *##')
    case "$h" in *.swift) [ "$h" = "$(basename "$f")" ] || echo "$f: $h";; esac
done
```

### 4.4: Remove unneeded imports and annotations

**Effort S · Tested in debug builds, imports also in Release**

- [x] Remove `import CoffeeCore` from `LowCoffeeWarning.swift`, `import SwiftData` from `CoffeeDetailsView.swift`, and `import Foundation` from the files of the app that build without it. If task 3.4 or another one needs an import again, keep it.
- [x] Remove `@MainActor` from the types in `CoffeeCore`, because it is the default isolation there. Keep it on the closure types of the use cases.

**Done when:** both configurations and `swift test` pass.

## 5. Equipment rules

### 5.1: Check equipment in the use cases

**Effort M · Not tried**

**Where:** [`CreateEquipment.swift:14`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Equipment/CreateEquipment.swift#L14), [`UpdateEquipment.swift`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Equipment/UpdateEquipment.swift), [`UpdateMaintenanceTemplate.swift`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Equipment/UpdateMaintenanceTemplate.swift), [`EquipmentFormView.swift:112`](../../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L112), [`MaintenanceTemplateForm.swift`](../../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift)

**Problem:** Only the forms trim the name, require it, keep grinder options to grinders and require a title for each maintenance step. Called directly, the use case saved a kettle with a blank name and grinder options. The architecture page says such rules belong in the use cases, as `CoffeeRules` does for coffees.

- [x] Write the tests first, in `EquipmentUseCasesTests`: a blank name is rejected when creating and updating, name and brand are trimmed, options of anything but a grinder are dropped, and a maintenance step without a title is rejected.
- [x] Add the checks to the use cases, with new cases in `EquipmentError`.
- [x] Add an `EquipmentDraft` like `CoffeeDraft` with tests in `FormDraftTests`, and use it in the form.
- [x] Replace `CreateEquipmentRequest` and `UpdateEquipmentRequest` with one type, because they are identical.

**Done when:** the new tests fail without the checks and pass with them. Adding, editing and retyping equipment works in the app as before.

## 6. To decide first

These change the screen that is used most or the way data is passed. Decide before building them.

### 6.1: Add a draft for the brew form

**Effort M · Not tried**

**Where:** [`BrewDrinkModalView.swift:39`](../../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L39), [`BrewParameterFormView.swift`](../../coffee-journey/coffee-journey/Views/Coffee/BrewParameterFormView.swift)

**Decision (27 December 2026):** Build it, together with 6.2. The screen looks and behaves as before.

**Problem:** The sheet keeps eight separate values and passes most of them through two child views. The code that takes over the values of a recipe exists twice. Coffees and recipes already have a draft.

- [x] Decide whether the simplification is worth changing the most used screen.
- [x] If so, add a `BrewDraft` to `CoffeeCore` with tests in `FormDraftTests`, and use it in the sheet.

**Done when:** the decision is noted here. If built, logging a brew stores the same values as before, for a normal and a stepless grinder.

### 6.2: Pass requests for brews and refills

**Effort M · Not tried**

**Where:** [`BrewDrinkModalView.swift:177`](../../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L177), [`RefillBeansModalView.swift:74`](../../coffee-journey/coffee-journey/Views/Coffee/RefillBeansModalView.swift#L74)

**Decision (27 December 2026):** Build it, together with 6.1.

**Problem:** All other writes pass a request. Here, the view creates the `Brew` or `Refill` itself. The refill also takes an unnamed `Bool`.

- [x] Decide together with 6.1, because both change the same code.
- [x] If so, add a `BrewRequest` and a `RefillRequest`, and make the initializers of `Brew` and `Refill` `package`, as in task 1.4.

**Done when:** the decision is noted here. If built, `Brew(...)` and `Refill(...)` don't compile in a view.

## Looked at and rejected

Don't pick these up without a new reason.

- **Sample data as a resource file:** the real data could end up in the released app, because resources probably can't be limited to debug builds.
- **`-internalize-at-link` to remove the mocks from the released app:** it is an internal compiler option, and SwiftData depends on key paths across modules. The mocks are made up, so they do no harm.
- **`Sendable` or `nonisolated` for all requests, drafts and projections:** they hold models and are only used on the main actor.
- **A build phase or package plugin for the source checks:** more setup than the test in 1.1, without a benefit.
- **Typed throws in the use cases:** they throw several unrelated error types.
