# Architecture overview

Coffee Journey is an iPhone app for logging coffee brews and dialing in recipes. It is written in SwiftUI and SwiftData, stores everything on the device and has no third-party dependencies.

This page describes how the app is built today. The reasons behind individual choices are in [decisions](decisions/README.md).

## Modules and layers

The UI is in the app target. The business logic is in the local Swift package `CoffeeCore` ([ADR 0011](decisions/0011-move-the-business-logic-into-a-package.md)). The app uses the package, never the other way round, and the package doesn't import SwiftUI. Widgets are in a target of their own, which also uses the package.

```mermaid
flowchart TD
    subgraph App["App target"]
        Views["Views<br/>SwiftUI screens and components"]
        Presentation["Presentation<br/>routers, sheets, alerts"]
    end
    subgraph Core["CoffeeCore"]
        Projections["Models/Projections<br/>derived read-only values"]
        UseCases["UseCases<br/>one struct per action"]
        Repositories["Persistence<br/>repositories and transactions"]
    end
    subgraph Widgets["Widget target"]
        Widget["Widgets<br/>timeline providers and views"]
    end
    Store[("SwiftData store")]

    Views -->|navigate, present| Presentation
    Views -->|derive values| Projections
    Views -->|write| UseCases
    UseCases --> Repositories
    Repositories --> Store
    Store -->|"read with @Query"| Views
    Store -->|"read only"| Widget
    Widget -->|derive values| Projections
```

Reads and writes take different paths ([ADR 0002](decisions/0002-read-with-query-write-through-use-cases.md)):

- **Reads:** views load models with `@Query` or follow relationships such as `coffee.brews`. They don't go through repositories.
- **Writes:** views call a use case. The use case changes the models and saves through a repository. Views never save the store themselves.

The compiler enforces part of this. The app can read the stored properties of a model but not change them, because they are `public internal(set)`. Repositories and single use cases are internal to the package. Views also can't create a `Coffee`, `Equipment`, `Brew`, `Refill`, `MaintenanceTemplate` or `MaintenanceInstance`, because their initializers are `package`. Nothing stops a view from inserting one of the other models or deleting any model through the `ModelContext`, so that part remains a convention.

Don't use `package(set)` for the models. SwiftData finds the property of a query by comparing key paths, and a bug in the Swift compiler makes those of the app and the package differ. Debug builds still work, but the release build crashes at launch. `SourceRulesTests` in the package checks the setters of every property. `QueryKeyPathTests` in the app's test target compares the key paths of some queried properties, to show that `internal(set)` still works with a new compiler.

All of this runs on the main actor, which is the default isolation for the app, the package and their tests. The package doesn't inherit the build settings of the app, so its Swift settings are repeated in [`Package.swift`](../coffee-journey/CoffeeCore/Package.swift). The widget target repeats them too. Keep all three the same.

### App target

| Folder in [`coffee-journey/coffee-journey`](../coffee-journey/coffee-journey) | Contents |
| --- | --- |
| `Views/` | Screens grouped by feature (`Coffee`, `Equipment`, `Search`, `Stats`, `Recovery`) and shared `Components` |
| `Presentation/` | Navigation, sheet and alert state, zoom transitions, the environment values for the use cases, opening links, and reloading the widgets |
| `Constants/` | SF Symbol names |
| `PreviewContent/` | Preview setup |

### Widget target

The widgets are in [`coffee-journey/coffee-journey-widgets`](../coffee-journey/coffee-journey-widgets). They run in their own process and only read the shared store ([ADR 0012](decisions/0012-share-the-store-through-an-app-group.md)).

- **Reading:** a timeline provider, or the query of a configurable widget, calls `WidgetStore.read` each time it needs data, so that no widget keeps the store open while the app migrates it. The result is `nil` if there is no store yet or it has another schema. The widget then asks to open the app.
- **Values:** a timeline entry holds plain values such as `NextBrew`, not models. They are derived in `Models/Projections/`, because the tests can't reach the code of the widget target.
- **Updates:** `WidgetReloader` in the app reloads all widgets after every save and once the store is open. A widget only has to plan for what changes with time, and for another try if it couldn't read the store.
- **Values that change with the day:** `CoffeeShelfProvider`, `MachineCareProvider` and `CoffeeFactsProvider` return an entry for now and one for each of the next 7 midnights, from `Calendar.midnights(after:count:)`. WidgetKit asks for new entries after the last one. It draws the entries in advance, so calculate such values from the date of the entry. Don't use the current time or a relative date format.
- **Random fact of the day:** `CoffeeFact.ofDay` uses the day as the seed of its random choice, because a widget can't store what it chose. The same day always gives the same fact, unless brews make another one possible.
- **Configurable widgets:** Machine Care and Coffee Facts use an `AppIntentConfiguration`. `MachineCareConfiguration` and `CoffeeFactsConfiguration` are their intents, with a parameter for each setting, and `EquipmentQuery` offers the equipment to choose from. The intents aren't discoverable, because they only configure a widget.
  - **Equipment is found by its name** until it has an identifier of its own ([schema tasks](tasks/schema-changes.md#identify-equipment-in-widgets-and-links)). If several have the same name, only the first is offered.
  - **Deleted or renamed equipment:** the query returns an entity for every name, even if it finds nothing (`MachineCare.storedChoices`). iOS would drop the choice otherwise, and the widget would show other equipment instead of asking to choose again.
  - **Don't rename** the intents, their parameters, the entity or the cases of `ShownNumber` and `FactStyle`. Widgets on the Home Screen store these names.
- **Widget gallery:** the preview shows the stored data, or a sample if there is none. iOS keeps this picture and doesn't draw it again when the data changes, so it can be out of date.
- **Opening a screen:** a widget links to an `AppLink` from `CoffeeCore`. `handlesAppLinks(tabCoordinator:)` in `Presentation/` receives the link and `AppLinkOpener` opens the screen: a sheet through the `SheetCoordinator`, or a page or the Stats tab through the `TabCoordinator`. It does nothing if something typed would be lost, or if an alert would end up above another page ([ADR 0013](decisions/0013-open-screens-from-widgets-with-links.md)). To add a link, add a case to `AppLink` and handle it in `AppLinkOpener`. The URL scheme isn't registered, because the links of widgets work without it.
- **Shared between widgets:** `WidgetStore.read` opens the store, reads from it and closes it. `WidgetStyle.swift` has the background, the style of names, the fonts of values and units, the color of the labels and the short message that replaces the content.
- **Shared with the app:** `Assets.xcassets`, `CJSymbol.swift`, four files in `Views/Components/` and two in `Views/Stats/` belong to both targets: the bean bag, the symbols of the equipment types, the colors and symbols for roast and freshness, and the formats for numbers and times of the Stats tab. To share another file, add the widget target to it in Xcode. Name the accent color as `Color(.accent)` in a widget, because `Color.accentColor` was blue in the previews.
- **Adding a widget:** add it to `CoffeeJourneyWidgets`. Don't change its `kind` later, because widgets on the Home Screen are tied to it.

### CoffeeCore package

| Folder in [`coffee-journey/CoffeeCore`](../coffee-journey/CoffeeCore) | Contents |
| --- | --- |
| `Sources/CoffeeCore/Models/` | Model extensions, `AppLink`, `PresentableError`, `DTOs/` (inputs for use cases and the drafts of forms) and `Projections/` |
| `Sources/CoffeeCore/Persistence/` | Repositories, transactions, opening the store, schema versions and migrations |
| `Sources/CoffeeCore/UseCases/` | Actions grouped by `Brew`, `Coffee`, `Equipment` and `Recipe` |
| `Sources/CoffeeCore/Constants/` | Input ranges, defaults and thresholds |
| `Sources/CoffeeCore/Extensions/` | Helpers for `Double` and `Calendar` |
| `Sources/CoffeeSampleData/` | Sample data for previews and for seeding the store. A separate module, of which release builds contain only the small mocks |
| `Tests/CoffeeCoreTests/` | Tests of the business logic |

- **Making something available to the app:** mark it `public`. A public struct also needs a written `public init` if the app creates it. Use `package` for what only `CoffeeSampleData` needs, and leave everything else internal.
- **In the Xcode project:** `CoffeeCore` is added as a folder and its libraries are linked to the app target. The widget target links only `CoffeeCore`. Don't add it as a package dependency, because Xcode then hides its tests from the schemes and test plans of the app.
- **Rules the compiler doesn't check:** it doesn't notice if the package imports a UI framework, or if a new schema version has public or `package(set)` setters. [`SourceRulesTests`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/SourceRulesTests.swift) reads the source files and finds both. If the package needs another framework that has nothing to do with the UI, add it to the list there. The tests are skipped on a device, because it can't read the files.

## Domain model

```mermaid
erDiagram
    Coffee ||--o{ Refill : "is restocked by"
    Coffee ||--o{ Recipe : has
    Coffee ||--o{ Brew : logs
    Recipe |o--o{ Brew : "is used for"
    Equipment |o--o{ Recipe : "is brewer of"
    Equipment |o--o{ Recipe : "is grinder of"
    Equipment |o--o| MaintenanceTemplate : has
    MaintenanceTemplate |o--o{ MaintenanceTemplateStep : contains
    MaintenanceTemplate |o--o{ MaintenanceInstance : "was completed as"
```

- **Coffee** is a bean on the shelf, including its remaining amount.
- **Recipe** holds the minimum and maximum of each brew parameter for one brewer and grinder on one coffee. It has no name ([ADR 0001](decisions/0001-identify-recipes-by-equipment-pair.md)). The suggested value for a brew is the midpoint of each range. The brewer and grinder are fixed once the recipe exists ([ADR 0009](decisions/0009-fix-a-recipes-equipment-after-creation.md)). Editing a recipe replaces only the ranges whose value was changed, while calibrating replaces all of them.
- **Brew** is one logged shot with its parameters, taste, clarity and a thumbs-up or thumbs-down rating.
- **Equipment** counts its uses. A **MaintenanceTemplate** is its checklist, created when its first steps are saved, and a **MaintenanceInstance** records one completed run.

Deleting a model affects its relations as follows:

| Deleted | Also deleted | Kept, with the link cleared |
| --- | --- | --- |
| Coffee | Its refills, recipes and brews | |
| Recipe | | Its brews |
| Equipment | Its maintenance template and steps | Its recipes, and its maintenance history |

### Projections

Values that can be calculated from stored data are not saved. Small types in `Models/Projections/` derive them from the models, for example `BeanFreshness`, `SupplyForecast` and `DialingInProgress`. They contain no formatting, which belongs to the views.

`BrewStatistics` feeds the Stats tab. It takes brews and refills, a `StatsPeriod`, the current date and a calendar, and derives the rhythm, consumption, quality and favorites for that period. The view loads only the data of the selected period. `BrewStatistics` only sees data that still exists, so the brews of a deleted coffee drop out of the stats.

`EquipmentStatistics` feeds the equipment page. It takes one piece of equipment and derives its brew figures, uses per month, maintenance history with the usual interval, and, for grinders, the grind settings of the five coffees brewed most in the last six months. It finds brews through the recipes of the equipment, so they can differ from the stored `totalUses`: brews of a deleted coffee or recipe drop out, while the counter keeps them.

## Use cases

Each action is a small struct with a `callAsFunction` method, such as `CreateRecipe` or `RefillBeans`. It receives its repositories through its initializer. Rules that must always hold are enforced here, even if a form already checks them. A broken rule throws an error such as `CoffeeError`, `EquipmentError` or `RecipeError`, before anything is changed.

The forms for coffees, recipes, equipment and brews keep their fields in a draft, such as `CoffeeDraft`. It starts with defaults or an existing model, knows whether the form is complete and creates the request for the use case.

The actions of one area are bundled into a struct of closures, such as `RecipeUseCases`. Views read it from the SwiftUI environment ([ADR 0003](decisions/0003-inject-use-cases-as-closures.md)):

```swift
@Environment(\.recipeUseCases) private var recipeUseCases
```

`UseCaseFactory.makeAll(context:)` wires repositories and use cases together and returns the bundles of all areas in one `UseCases` struct. The app calls it in `coffee_journeyApp` once the store is open, and previews call it with an in-memory store. Both inject all bundles at once with the `useCases(_:)` modifier from `UseCaseEnvironment.swift`. The environment defaults come from `UseCases.notInjected` and call `fatalError`, so using a bundle that was not injected crashes immediately.

To add an action, extend the bundle, its factory and `UseCases.notInjected`. Only the package can create a bundle, but its closures can be replaced from outside.

### Example: saving a brew

`BrewDrink` combines three smaller use cases in one transaction:

```mermaid
sequenceDiagram
    participant View as BrewDrinkModalView
    participant Brew as BrewDrink
    participant Tx as PersistenceTransaction
    participant Steps as Smaller use cases

    View->>Brew: brew(request)
    Brew->>Tx: perform
    Tx->>Steps: UpdateRecipeFromBrew
    Tx->>Steps: IncrementEquipmentUses (grinder and brewer)
    Tx->>Steps: RecordBrew
    Tx->>Tx: save once, or roll back on error
    Tx-->>View: RecipeRangeExpansion
```

- A thumbs-up brew widens the recipe's ranges to include its values. A thumbs-down brew leaves the ranges unchanged. Both mark the recipe as last used, so the next brew starts with it.
- Doses, grind settings and outputs are rounded to one decimal before they are stored, because steppers add up rounding errors. The recipe use cases do the same, and the equipment use cases do it for the starting point of a grinder.
- Equipment uses are counted only if the recipe has both a brewer and a grinder.
- The view passes a `BrewRequest`. `BrewDrink` creates the `Brew` from it, with the current date and the age of the beans.
- `RecordBrew` adds the brew to the coffee and subtracts the dose from the remaining amount.
- The returned `RecipeRangeExpansion` says which ranges grew. `SweetSpotTracker` keeps this in memory so the recipe can highlight a new sweet spot.

### Example: deleting a brew

`DeleteBrew` takes back what saving the brew changed, also in one transaction:

- The coffee gets the dose back if the brew was made after the last refill. An empty coffee stays empty, because emptying stores no date and the brew may be older.
- The coffee's brew count and the uses of the grinder and brewer go down by one. Uses since the last maintenance go down only if the brew was made after it.
- The recipe keeps its ranges, because they don't record which brew widened them.

## Persistence

**Repositories** are protocols with SwiftData implementations. `SwiftDataRepositoryBase` provides the common create, update and delete operations. Failed operations throw a `PersistenceError`.

**Saving:** all repositories share one `SwiftDataPersistenceContext`. Its `commitOrDefer()` saves immediately, unless a transaction is active. In that case the transaction saves once at the end, or rolls everything back if a step throws. Nested transactions join the outer one. Use a transaction when an action has several steps that must succeed together ([ADR 0004](decisions/0004-save-multi-step-changes-in-a-transaction.md)).

**Schema versions:** the model classes live inside versioned schemas in `Persistence/Schema/` ([ADR 0005](decisions/0005-define-models-in-versioned-schemas.md)). The current version is `SchemaV6`. The rest of the app uses typealiases such as `typealias Coffee = SchemaV6.Coffee`, and computed properties are added in extensions in `Models/`.

**Location:** the store is in the app group `group.com.jschenkemeyer.coffee-journey`, under `Library/Application Support/Store`, so that widgets can read it ([ADR 0012](decisions/0012-share-the-store-through-an-app-group.md)). Every target that opens it needs the app group in its entitlements. Outside `Library`, Xcode can't copy files from an app group on a device. Earlier versions kept the store in the app's own folder, and one in the root of the app group. `StoreMove` copies it from there before the first opening, and deletes the old files once the new store is open. If the store cannot be moved or the app group is missing, the app shows `StoreRecoveryView` and leaves the old store as it is.

**Opening the store:** `ContainerFactory.open` copies the store into `MigrationBackup` before a migration, and doesn't migrate if that fails. The copy is deleted once the store is open. If the store cannot be opened, the app shows `StoreRecoveryView`, where the data can be exported, instead of `ContentView` ([ADR 0010](decisions/0010-copy-the-store-before-migrating.md)).

To change a stored property:

1. Copy the latest schema to a new `SchemaV*` and make the change there. Leave released versions untouched.
2. Declare new stored properties as `public internal(set) var`, not `package(set)`, and extend the initializers. Keep an initializer `package` unless the app or its tests use it. `SourceRulesTests` fails if a property has another setter.
3. Add the schema and a migration stage to `CoffeeJourneyMigrationPlan`. A lightweight stage is enough for a new optional property. Use a custom stage if existing data has to be transformed.
4. Point the typealiases in `Models/` and the schema in `ContainerFactory` at the new version.
5. For a custom stage, add a test to `MigrationTests`. The tests there open older stores through `ContainerFactory`, so they always migrate to the current version.

## Navigation and presentation

`ContentView` hosts the Coffee, Equipment and Stats tabs. Shared state objects are passed through the environment ([ADR 0006](decisions/0006-present-screens-through-coordinators-and-routers.md)):

- **`TabCoordinator`:** holds the selected tab and the routers, so that code outside of a tab can open one of its pages.
- **`Router`:** each tab that pushes pages has its own. The Stats tab only displays numbers, so it has none. The tab is a `NavigationSplitView`: `selection` is the item picked on the shelf, and `path` holds the pages pushed on top of it. `RouterView` maps each `Route` to its screen.
- **`SheetCoordinator`:** holds the one active sheet for the whole app. `SheetCoordinatorView` maps each `ActiveSheet` to its screen.
- **`AlertCoordinator`:** views catch errors and pass them to `show(_:)`. Errors that conform to `PresentableError` supply their own title and message. Each sheet has its own coordinator, so an alert appears above the sheet that caused it.
- **`SweetSpotTracker`:** remembers which recipe ranges a brew just widened, until the recipe page is left. It is kept in memory only, so a sweet spot is not celebrated again after a relaunch.

To add a screen, add a case to `Router.Route` or `SheetCoordinator.ActiveSheet` and map it in the matching view.

## Motion and haptics

- **Haptics confirm success:** a view sets a flag only after its use case has returned, and `.sensoryFeedback(.success, trigger:)` plays on that flag. A failed save never feels successful. Saving a brew, a refill and a maintenance each play one success haptic. Checking a maintenance step plays a light tap, unchecking plays nothing.
- **Reduce Motion:** use `animationUnlessReduceMotion(_:value:)` instead of `animation(_:value:)`, so changes snap into place when Reduce Motion is on. Haptics still play.
- **Changes under a closing sheet:** values that change while a sheet still covers them, such as shelf numbers after a brew, use `animationAfterSheet(value:)`. It waits `sheetClearDelay`, so the change is seen once the sheet is gone. Both helpers are in `Views/Components/ReduceMotionAnimation.swift`.
- **Where the moment happens:** don't animate the button that closes a sheet, because the sheet leaves before the animation is seen. Show the change on the screen underneath instead. Prefer shape changes such as `.symbolEffect(.replace)` over brief motion such as a bounce.
- **New sweet spot:** the widened `RangeBar` shows sparkles, and `sweetSpotWash()` on the parameters grid flashes the row once. Under Reduce Motion only the sparkles are shown. Until the recipe page is seen, `RecipeRow` in the coffee overview and recipe list also shows sparkles after the equipment name.

## Tests, previews and sample data

- **Tests** use Swift Testing. Those of the business logic are in `CoffeeCoreTests`, grouped into `Models`, `Persistence`, `Projections` and `UseCases`, with `SourceRulesTests` next to them. Those of the presentation code, and of how the app queries the models, are in the app's test target `coffee-journey-tests`. They run against real repositories on an in-memory store instead of mocks ([ADR 0007](decisions/0007-test-with-an-in-memory-store.md)). Migration tests use a store on disk.
- **Running the tests:** the `coffee-journey` and `coffee-journey Data seeded` schemes run both test targets on iOS, through `coffee-journey.xctestplan`. While working on the business logic, `swift test` in `coffee-journey/CoffeeCore/` is faster, because it runs on macOS without a simulator. It doesn't replace a run on iOS, because the two systems can behave differently.
- **Previews** use `#Preview(traits: .sampleData)`, which provides an in-memory store with sample data and all use cases. The sample data is in `CoffeeSampleData`, because code in the app can't change models. Its public functions and mocks exist in every configuration, so previews and the app need no `#if DEBUG`.
- **Debug flags in `CoffeeSampleData`:** the data of `SampleDataFactoryV2` comes from a real store and must not be part of the released app. It is inside `#if DEBUG`, and `seedContext` and `seedIfRequested` do nothing in release builds. Code that sets properties of a model needs the flag too, because it depends on `@testable import CoffeeCore`, which release builds don't support. A mock avoids this by passing the value to a `package` initializer, as `previewCoffee` does with `lastUsed`. Mocks outside the flag are part of the released app, so use only made-up data there. No code in the released app uses them, but the Swift compiler marks every `public` symbol of a module so that the linker keeps it. The same is true for unused `public` code in `CoffeeCore`.
- **Release build:** debug builds and tests don't notice a missing `#if DEBUG` in `CoffeeSampleData`, and some crashes only happen in a release build. Before merging, run both commands in `coffee-journey/`:

  ```sh
  # Builds the app the way it is released.
  xcodebuild build -scheme coffee-journey -configuration Release \
    -destination 'generic/platform=iOS Simulator'
  # Runs all tests in a release build. The tests of the app also start it.
  xcodebuild test -scheme coffee-journey -configuration Release ENABLE_TESTABILITY=YES \
    -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
  ```

  The second command doesn't replace the first, because `ENABLE_TESTABILITY` could hide a `@testable import` without its `#if DEBUG`. It also only covers the first screen, with the data that is in that simulator. If a change affects other screens, open them in the release app by hand.
- **Sample data in the app:** run the `coffee-journey Data seeded` scheme. It passes `-seedSampleData`, which fills the store in debug builds if it has no coffees.
