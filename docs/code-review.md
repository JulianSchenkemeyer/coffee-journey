# Code review: Coffee Journey

> **Completed on 26 December 2026.** Of the 68 findings, 44 are fixed. The other 24 are moved to the [accessibility tasks](tasks/accessibility.md) (21) and the [schema tasks](tasks/schema-changes.md) (3). This page stays as a record and is no longer updated. The findings describe the code at the time of the review, so line numbers may no longer match.

Reviewed on 24 December 2026 at commit `4e4d0ad`. The review covers the whole app: architecture, code quality, performance, accessibility, and places where newer Swift and SwiftUI features would help.

## Summary

The foundation is solid. The layers match the documented architecture, multi-step saves roll back correctly, the schema versions are properly frozen, and all 162 tests pass. Most of the serious problems are in the step between a form and a use case, where data gets changed or duplicated without the user noticing.

Six findings are rated High:

| ID | Finding | Effort | Status |
| --- | --- | --- | --- |
| [Q1](#q1-the-release-configuration-does-not-compile) | The Release configuration does not compile | S | ✅ Fixed |
| [Q2](#q2-a-double-tap-saves-the-same-brew-twice) | A double tap saves the same brew twice | S | ✅ Fixed |
| [Q3](#q3-bean-age-is-one-day-too-low-for-about-half-of-all-brews) | Bean age is one day too low for about half of all brews | S | ✅ Fixed |
| [A1](#a1-editing-a-recipe-erases-its-dialed-in-ranges) | Editing a recipe erases its dialed-in ranges | S–M | ✅ Fixed |
| [A2](#a2-changing-a-recipes-equipment-rewrites-its-brew-history) | Changing a recipe's equipment rewrites its brew history | S or L | ➡️ Guard in place, snapshot moved to the [schema tasks](tasks/schema-changes.md) |
| [X1](#x1-the-rating-sliders-cannot-be-used-at-the-largest-text-size) | The rating sliders cannot be used at the largest text size | S | ✅ Fixed |

| Area | High | Medium | Low | Total |
| --- | --- | --- | --- | --- |
| [Architecture](#architecture) | 2 | 4 | 5 | 11 |
| [Code quality](#code-quality) | 3 | 5 | 9 | 17 |
| [Performance](#performance) | 0 | 4 | 4 | 8 |
| [Accessibility](#accessibility) | 1 | 14 | 8 | 23 |
| [Newer Swift and SwiftUI features](#newer-swift-and-swiftui-features) | 0 | 2 | 7 | 9 |

### Suggested order

1. ✅ **Stop wrong data and unblock releases (done):** Q1, Q2, Q3, A1 and the short-term guard from A2. Each day of use can add more wrong brews.
2. ✅ **Small fixes with a visible effect (done):** X1, X2, X4, Q4, Q5, Q6, Q7, M1. M3 was done along with X1 and X2.
3. ✅ **Protect the data (done):** A5 and A6, before the next schema change.
4. ✅ **Performance (done):** P4 and P5 are small. Profile before starting P1, P2 and P3.
5. ✅ **Wrong data and behaviour (done):** A3, A4, A8 and Q8 to Q14.
6. ✅ **Code cleanup (done):** A7, A10, A11, Q15 to Q17, P6, P7 and M4 to M9.
7. ➡️ **The rest (moved):** X3, X5 to X23 and M2 to the [accessibility tasks](tasks/accessibility.md), and P8 with the open parts of A2 and A9 to the [schema tasks](tasks/schema-changes.md).

### Decisions for you

These findings question behaviour that is documented or tested, so they need your decision before anyone changes the code:

- **A1:** should saving the recipe form reset ranges? A test expects it. **Decided:** only for values the user changed.
- **A2:** may a recipe that already has brews change its equipment? The answer extends [ADR 0001](decisions/0001-identify-recipes-by-equipment-pair.md) and needs a new ADR. **Decided:** no, the equipment of every existing recipe is fixed.
- **A4:** should deleting a brew restore the beans? The architecture page says it does not. **Decided:** yes, along with the brew and equipment counts. A coffee that is already empty stays empty.
- **A5:** a recovery path for a store that cannot be opened extends [ADR 0005](decisions/0005-define-models-in-versioned-schemas.md) and probably needs a new ADR. **Decided:** copy the store before each migration and show a recovery screen ([ADR 0010](decisions/0010-copy-the-store-before-migrating.md)).
- **Q3:** should bean ages that are already stored be corrected in a migration? **Decided:** no, they stay as they are.
- **Q6:** should a thumbs-down brew count as using the recipe? The architecture page and a test say no. **Decided:** yes, every brew marks its recipe as last used.
- **M3:** should the taste and clarity sliders fill from the centre? **Decided:** yes.

## How to read the findings

**Severity**

- **High:** wrong data, a blocked release, or a core task that some users cannot complete.
- **Medium:** a clear cost for users or maintenance.
- **Low:** minor or only relevant later.

In the last section, the rating stands for the value of adopting the feature.

**Effort:** S is up to a few hours, M about a day, L several days. These are rough estimates.

**Evidence**

- **Reproduced:** observed by running the app, a build, or the code in question.
- **Confirmed in code:** follows from reading the code and its callers.
- **Likely:** depends on framework behaviour or device conditions that were not tested.

File paths are relative to `coffee-journey/coffee-journey` unless they start with `coffee-journey-tests` or `coffee-journey.xcodeproj`.

---

## Architecture

### A1. Editing a recipe erases its dialed-in ranges

**High** · Effort S–M · Reproduced

**Status:** ✅ Fixed. Saving replaces only the ranges whose value was changed.

**Where:** [`RecipeFormView.swift:71-81`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormView.swift#L71-L81), [`UpdateRecipe.swift:22-31`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Recipe/UpdateRecipe.swift#L22-L31)

**Problem:** The form loads only the midpoint of each range. `UpdateRecipe` then writes that value to both the minimum and the maximum. Every save collapses all five ranges, even if only the grinder was changed or nothing at all. The form does not mention this. Calibrating does the same on purpose, but shows the old and new values first.

**Consequences:** Good brews have widened a recipe to 18.0–19.4 g and grind 9–11. The user opens Edit to correct the brewer and confirms. The recipe is now 18.7 g and grind 10. Weeks of dialing in are gone, with no warning and no undo.

**Solution:** Replace a range only if the user changed its value. Make the parameters in `UpdateRecipeRequest` optional and send `nil` for unchanged ones:

```swift
if let temperature = request.temperature {
    recipe.minTemperature = temperature
    recipe.maxTemperature = temperature
}
```

Alternatively, let Edit change only the equipment and leave all values to Calibrate. The test `updateRecipeCollapsesRangesToSingleValue` in [`RecipeUseCasesTests.swift:224`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/UseCases/RecipeUseCasesTests.swift#L224) expects the current behaviour and has to change too.

### A2. Changing a recipe's equipment rewrites its brew history

**High** · Effort S for a guard, L for a snapshot · Reproduced

**Status:** ➡️ Partly fixed, the rest is moved. The guard is in place. A recipe's equipment is fixed once it exists, with or without brews ([ADR 0009](decisions/0009-fix-a-recipes-equipment-after-creation.md)). Storing the equipment on each brew moved to the [schema tasks](tasks/schema-changes.md#a2-store-the-equipment-on-each-brew).

**Where:** [`UpdateRecipe.swift:20-21`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Recipe/UpdateRecipe.swift#L20-L21), [`SchemaV6.swift:41-56`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L41-L56), [`BrewHistoryView.swift:86`](../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L86), [`BrewModel.swift:72`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/BrewModel.swift#L72)

**Problem:** A brew does not store which equipment was used. It looks it up through its recipe. ADR 0001 says the equipment pair *is* the recipe's identity, but the pair can still be changed on a recipe that already has brews.

**Consequences:**

- After changing the grinder from G1 to G2, all old brews claim to have used G2. The favourite equipment in Stats changes with them.
- Grind settings from two different scales end up in one recipe.
- After a recipe is deleted, its brews show "Unknown Equipment", and a stepless grind of 12.5 loses its decimal.

**Solution:**

- **Short term:** reject a changed pair in `UpdateRecipe` if the recipe has brews, and suggest creating a new recipe.
- **Long term:** store the brewer, grinder and grind precision on each brew in a new schema version, filled from the current recipe. Pairs that were already edited cannot be recovered.

### A3. Equipment can change its type while recipes use it

**Medium** · Effort S · Reproduced

**Status:** ✅ Fixed. Equipment that recipes use keeps its type, in the form and in `UpdateEquipment`. It can only change to the type its recipes need, which repairs equipment that was changed before. `CreateRecipe` checks both types.

**Where:** [`UpdateEquipment.swift:15`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Equipment/UpdateEquipment.swift#L15), [`EquipmentFormView.swift:38`](../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L38), [`CreateRecipe.swift:16`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Recipe/CreateRecipe.swift#L16)

**Problem:** Nothing prevents a grinder that is used in recipes from becoming a kettle. The recipe use cases also do not check the types they receive.

**Consequences:** The recipe has a kettle as its grinder, and its suggested grind is rounded to whole numbers. The recipe form cannot show the current selection, because its picker lists only grinders.

**Solution:** Throw from `UpdateEquipment` if the type changes while `brewerRecipes` or `grinderRecipes` is not empty, and disable the picker in that case. Check the types in `CreateRecipe` and `UpdateRecipe` as well.

### A4. Deleting a mistaken brew leaves the stock and counters wrong

**Medium** · Effort M · Reproduced

**Status:** ✅ Fixed. Deleting a brew gives its dose back if it was made after the last refill, and lowers the brew and equipment counts. An empty coffee stays empty. `totalBrews` and `brewsSinceRefill` are still stored, so dropping them with the next schema version remains open.

**Where:** [`DeleteBrew.swift:12-14`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Brew/DeleteBrew.swift#L12-L14), [`RecordBrew.swift:15-17`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Brew/RecordBrew.swift#L15-L17), [`CoffeeDetailsView.swift:41`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L41)

**Problem:** Saving a brew reduces the beans and raises three kinds of counters. Deleting it reverses none of that. The [architecture page](architecture.md) documents this without giving a reason. It also says that values which can be calculated are not stored, but `totalBrews` is stored and could be calculated.

**Consequences:** Brews cannot be edited, so a wrong entry has to be deleted and logged again. The beans are then subtracted twice, and the brew count in the header is higher than the number of brews in the history. Q2 makes this more frequent.

**Solution:** Show `coffee.brews.count` and drop `totalBrews` with the next schema version. `brewsSinceRefill` is stored but never read, so it can go too. If you want deleting to restore the dose, do it in a transaction and only for brews since the last refill or emptying. Emptying does not store a date today, so that case needs a rule.

### A5. If the store cannot be opened, the app crashes without the reason

**Medium** · Effort M · Confirmed in code

**Status:** ✅ Fixed. The store is copied before a migration, and a recovery screen replaces the crash.

**Where:** [`ContainerFactory.swift:17-27`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/ContainerFactory.swift#L17-L27)

**Problem:** Any error while opening or migrating the store ends in `fatalError("Create Failed")`. The actual error is discarded, and there is no copy of the store from before the migration.

**Consequences:** If a migration fails, for example because the disk is full, the app crashes on every launch and the crash log does not say why. Most people would then delete the app, which also deletes their data. Protecting that data is the reason ADR 0005 exists.

**Solution:** First, include the error in the log and in the crash message. Then let `create` throw and show a recovery screen that leaves the store untouched and can export it. Before a migration, copy the store together with its `-wal` and `-shm` files.

### A6. The behaviour the ADRs rely on is not fully tested

**Medium** · Effort M · Confirmed in code

**Status:** ✅ Fixed. All listed areas have tests. Migrations are tested from versions 1, 4 and 5, which together run every stage.

**Where:** [`CoffeeUseCasesTests.swift:137`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/UseCases/CoffeeUseCasesTests.swift#L137), [`RecipeUseCasesTests.swift:312`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/UseCases/RecipeUseCasesTests.swift#L312), [`EquipmentUseCasesTests.swift:193`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/UseCases/EquipmentUseCasesTests.swift#L193), [`MigrationTests.swift:126-131`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/Persistence/MigrationTests.swift#L126-L131)

**Problem:** These areas have no tests:

- What happens to related data when a coffee, recipe or piece of equipment is deleted.
- A rollback of `BrewDrink`, the main reason for ADR 0004.
- Migrations from schema versions 1 to 4. The existing migration test also builds its own container instead of using `ContainerFactory`.
- Reordering, keeping and deleting maintenance steps.
- The search predicates, `SweetSpotTracker` and `StatsFormat`.

**Consequences:** Each new schema version is a copy of the last one. A wrong delete rule in that copy would pass every test and could remove user data. A trial run found no such bug today, including a migration from version 1 to 6.

**Solution:** Add one test for each row of the delete table on the architecture page, one `BrewDrink` test that fails halfway, and a migration test from version 1 to the latest through `ContainerFactory`. Testing failed saves is already listed in [improvements.md](improvements.md).

### A7. Coffee rules are enforced only in the forms

**Low** · Effort S · Reproduced

**Status:** ✅ Fixed. Adding and editing a coffee and refilling check their values in the use case and throw a `CoffeeError`.

**Where:** [`CreateCoffee.swift:13-31`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Coffee/CreateCoffee.swift#L13-L31), [`UpdateCoffee.swift:12-19`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Coffee/UpdateCoffee.swift#L12-L19), [`AddCoffeeModalView.swift:92-99`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/AddCoffeeModalView.swift#L92-L99), [`CreateCoffeeRequest.swift:11`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/DTOs/CreateCoffeeRequest.swift#L11)

**Problem:** The architecture page says that use cases enforce the rules, even if a form already checks them. Recipes do this, coffees do not. The forms also continue if their duplicate check fails. `CoffeeCreationError` exists but is never used.

**Consequences:** `CreateCoffee` accepts a duplicate coffee with −5 g and a rating of 99. The forms prevent this today, but a second way to add coffees, such as an import or a shortcut, would have no protection.

**Solution:** Check name, roaster, amount, rating and uniqueness in both use cases, and throw a `CoffeeError` that works like `RecipeError`.

### A8. A used-up coffee can stay in stock with 0 g

**Low** · Effort S · Reproduced

**Status:** ✅ Fixed. The amount left is rounded to one decimal after each brew and refill. A remainder that is already stored disappears with the next brew or refill.

**Where:** [`RecordBrew.swift:17`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Brew/RecordBrew.swift#L17), [`CoffeeShelfView.swift:24-34`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfView.swift#L24-L34)

**Problem:** Repeatedly subtracting decimal doses leaves tiny remainders, but the shelf compares with exactly zero.

**Consequences:** Thirteen brews of 18.2 g and one of 13.4 g use up 250 g on paper. In the store, 0.00000000000005 g remain, so the coffee is still listed as in stock with "0 g".

**Solution:** Round the result with the existing `roundTo(places: 1)`.

### A9. Maintenance history does not say which equipment it belongs to

**Low** · Effort S now, M with a schema change · Reproduced

**Status:** ➡️ Partly fixed, the rest is moved. The unused `DeleteMaintenanceTemplate` is removed. Storing the equipment on each entry moved to the [schema tasks](tasks/schema-changes.md#a9-store-the-equipment-on-each-maintenance-entry). It is needed before building a history screen.

**Where:** [`SchemaV6.swift:248-264`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L248-L264), `DeleteMaintenanceTemplate.swift:15-18`

**Problem:** A completed maintenance links only to its template. It is deliberately kept when the equipment is deleted, but then nothing says what it belonged to. `DeleteMaintenanceTemplate` also only clears the link, so the template and its steps stay in the store.

**Consequences:** No screen shows the history or deletes a template yet, so users do not notice. A future history screen would find entries it cannot label.

**Solution:** Delete the template through the repository, or remove the unused use case. Before building a history screen, store the equipment and its name on each entry. That needs a new schema version.

### A10. Previews read and write through different contexts

**Low** · Effort S · Reproduced

**Status:** ✅ Fixed. Previews use the container's main context for reading and writing.

**Where:** [`PreviewUsecaseEnvironment.swift:36-40`](../coffee-journey/coffee-journey/PreviewContent/PreviewUsecaseEnvironment.swift#L36-L40)

**Problem:** In previews, the use cases get a new `ModelContext`, while the views read from the container's main context. The app itself shares one context.

**Consequences:** Actions in a preview can appear to do nothing. In a trial with two contexts, calibrating a recipe saved nothing and deleting a coffee did not delete it.

**Solution:** Pass `context.mainContext` to the use cases.

### A11. Small gaps in ownership, settings and documents

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. The routers are `@State`, the project targets iOS 27.3, ADR 0008 is accepted and the plan is corrected.

**Where:** [`ContentView.swift:13-14`](../coffee-journey/coffee-journey/ContentView.swift#L13-L14), [`project.pbxproj:317`](../coffee-journey/coffee-journey.xcodeproj/project.pbxproj#L317), [`project.pbxproj:376`](../coffee-journey/coffee-journey.xcodeproj/project.pbxproj#L376)

**Problem:**

- The two routers are plain properties of `ContentView`, not `@State`.
- The project still sets iOS 26.0 as its deployment target, while the targets use 27.3.
- [ADR 0008](decisions/0008-target-the-newest-ios-release.md) is still "Proposed", although it is already in effect.
- The recipe name plan refers to notes that are no longer in `CLAUDE.md`.

**Consequences:** None of this causes a bug today. If `ContentView` is ever recreated, navigation in both tabs would reset. A new target would inherit the old iOS version.

**Solution:** Use `@State` for the routers, set 27.3 at project level, accept the ADR and correct the plan.

---

## Code quality

### Q1. The Release configuration does not compile

**High** · Effort S · Reproduced

**Status:** ✅ Fixed. The Release build is a documented step before merging. There is no CI yet.

**Where:** [`DialingInChartView.swift:254-269`](../coffee-journey/coffee-journey/Views/Coffee/Charts/DialingInChartView.swift#L254-L269), [`CoffeeDetailsView.swift:197-223`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L197-L223), [`DateHelper.swift:10`](../coffee-journey/CoffeeCore/Sources/CoffeeSampleData/DateHelper.swift#L10), and the `#Preview` blocks in most views

**Problem:** Everything in `PreviewContent` exists only in debug builds (`#if DEBUG`), but the previews and two preview helper functions that use it do not have that condition. A Release build stops with errors such as `cannot find 'DateHelper' in scope` and `cannot find 'SampleDataModifier' in scope`.

**Consequences:** The app cannot be archived for TestFlight or the App Store, and it cannot be profiled in Instruments with the shared scheme. Debug builds and tests do not show the problem.

**Solution:** Wrap the previews and preview helpers in `#if DEBUG`. Then add a Release build to the steps before merging, ideally in CI, so this does not come back:

```sh
xcodebuild build -scheme coffee-journey -configuration Release \
  -destination 'generic/platform=iOS Simulator'
```

### Q2. A double tap saves the same brew twice

**High** · Effort S · Reproduced

**Status:** ✅ Fixed, including refilling and completing maintenance.

**Where:** [`BrewDrinkModalView.swift:167-194`](../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L167-L194)

**Problem:** The thumbs buttons start a `Task` and stay active until the sheet has closed. Nothing blocks a second tap.

**Consequences:** In the simulator, a double tap stored two brews 77 ms apart. The beans dropped by 37.4 g instead of 18.7 g. This also raises the equipment uses twice and distorts the charts. Deleting the extra brew does not restore the beans (see A4).

**Solution:** Set a flag before the task starts, and disable the buttons while it is set:

```swift
guard !isSaving, let selectedRecipe else { return }
isSaving = true
// …
} catch {
    isSaving = false
    alertCoordinator.show(error)
}
```

Refilling ([`RefillBeansModalView.swift:66-74`](../coffee-journey/coffee-journey/Views/Coffee/RefillBeansModalView.swift#L66-L74)) and completing maintenance ([`MaintenanceView.swift:90-108`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceView.swift#L90-L108)) have no such protection either. A double tap was not tried there, but they should get the same flag.

### Q3. Bean age is one day too low for about half of all brews

**High** · Effort S, plus a decision about stored values · Reproduced with the exported data

**Status:** ✅ Fixed for new brews. Ages that are already stored stay as they are.

**Where:** [`CoffeeModel.swift:36-42`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/CoffeeModel.swift#L36-L42), [`BeanFreshness.swift:18-20`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/BeanFreshness.swift#L18-L20), stored at [`BrewDrinkModalView.swift:172`](../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L172)

**Problem:** The code counts full 24-hour periods instead of calendar days. The roast date picker shows only a date, but keeps the time at which the form was opened.

**Consequences:** Beans roasted on 20 April, entered at 09:17 and brewed on 5 May at 09:04, count as 14 days old instead of 15. In the sample data, which was exported from the real store, 132 of the 261 brews with a bean age are one day too low (calculated for the Berlin time zone). This moves brews to the wrong week in "Best by Bean Age" and delays the resting and peak labels.

**Solution:** Compare the start of both days, in one shared function:

```swift
calendar.dateComponents(
    [.day],
    from: calendar.startOfDay(for: roastDate),
    to: calendar.startOfDay(for: now)
).day
```

Add a test with a late roast time and an early brew time. The current tests use the same time for both dates, so they cannot find this. Stored ages can be recalculated in a migration for brews whose refill is still known.

### Q4. Switching tabs discards unsaved coffee edits

**Medium** · Effort S · Reproduced

**Status:** ✅ Fixed. All forms that loaded in `onAppear` now set their values in `init`.

**Where:** [`CoffeeEditView.swift:46-48`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeEditView.swift#L46-L48)

**Problem:** The edit page loads the stored values in `onAppear`, which runs again when the user returns to the tab.

**Consequences:** The user writes long tasting notes, looks something up in the Equipment tab and comes back. The page is still open, but the text is gone, without a warning.

**Solution:** Set the initial `@State` values in `init(coffee:)`, as `BrewDrinkModalView` already does. Do the same in the other forms that load in `onAppear`, for consistency.

### Q5. Rounding errors trigger a false "new sweet spot"

**Medium** · Effort S · Rounding reproduced, effect confirmed in code

**Status:** ✅ Fixed. Values are rounded to one decimal when saved. Old recipe limits are rounded with the next thumbs-up brew.

**Where:** [`RecipeFormContent.swift:72-75`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L72-L75), [`UpdateRecipeFromBrew.swift:28-31`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Brew/UpdateRecipeFromBrew.swift#L28-L31)

**Problem:** A stepper with a step of 0.1 collects small errors. Five steps from 18.0 give 18.500000000000007, and the recipe stores that. The suggested value for the next brew is rounded to 18.5, which is now slightly below the minimum.

**Consequences:** The user brews with exactly the suggested values and rates the brew thumbs-up. The app celebrates a new sweet spot and shows "18.5–18.5 g", although nothing has changed.

**Solution:** Round doses, grind settings and outputs to one decimal in `CreateRecipe`, `UpdateRecipe`, `CalibrateRecipe` and `BrewDrink`. Round the stored limits as well before comparing, so existing recipes are covered.

### Q6. The "last used recipe" ignores thumbs-down brews

**Medium** · Effort S · Confirmed in code

**Status:** ✅ Fixed. Every brew sets `lastUsed`. Ranges still widen only for thumbs-up.

**Where:** [`UpdateRecipeFromBrew.swift:17-19`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Brew/UpdateRecipeFromBrew.swift#L17-L19), [`BrewDrinkModalView.swift:47-58`](../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L47-L58)

**Problem:** `lastUsed` is only set for thumbs-up brews, but it decides which recipe the next brew starts with. The architecture page and a test describe this on purpose, as part of "a thumbs-down brew leaves the recipe unchanged".

**Consequences:** While dialing in a new grinder, most brews are rated down. The brew sheet keeps preselecting the old recipe, so a brew is easily logged for the wrong grinder.

**Solution:** Set `lastUsed` for every brew, and widen the ranges only for thumbs-up. Adjust the test and the architecture page.

### Q7. Missing clarity ratings are shown as "Clean"

**Medium** · Effort S · Confirmed in code

**Status:** ✅ Fixed. The clarity row is hidden if there is no rating.

**Where:** [`BrewModel.swift:62-65`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/BrewModel.swift#L62-L65), [`BrewHistoryView.swift:119-138`](../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L119-L138)

**Problem:** Brews from before the clarity rating existed have no value, but the history shows them as "Clean".

**Consequences:** 149 of the 358 exported brews show a rating that was never given. The dialing-in chart correctly leaves them out, so the two screens contradict each other.

**Solution:** Make `clarityDescription` optional and hide the row if there is no value.

### Q8. Clearing the title of a maintenance step deletes the step

**Medium** · Effort S · Deletion confirmed in code, crash likely

**Status:** ✅ Fixed. The form can't be confirmed while a step has no title, and only new steps without any text are dropped. Deleting a step while editing it was tested in the simulator and does not crash.

**Where:** [`MaintenanceTemplateForm.swift:53-66`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L53-L66), [`MaintenanceTemplateForm.swift:83-94`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L83-L94), [`UpdateMaintenanceTemplate.swift:31-34`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Equipment/UpdateMaintenanceTemplate.swift#L31-L34)

**Problem:** Saving silently drops steps with an empty title, and the use case then deletes them from the store. Separately, each row uses a binding to a position in the array. That position may no longer exist after a step is deleted while its text field is active.

**Consequences:** A user who clears a title to rewrite it, and confirms too early, loses the step and its notes. Deleting a step while editing it could crash, but this was not tested.

**Solution:** Disable the confirm button while an existing step has no title, and drop only new blank steps. Use `ForEach($steps) { $step in … }` and delete by ID.

### Q9. An empty shelf gives the wrong advice

**Low** · Effort S · Reproduced

**Status:** ✅ Fixed. Both shelves and searches without results show an empty state. The warning and the heading appear only if they have content.

**Where:** [`CoffeeShelfView.swift:38-40`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfView.swift#L38-L40), [`CoffeeShelfView.swift:105`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfView.swift#L105)

**Problem:** The low-coffee warning and the "Previous" heading also appear when there are no coffees. The equipment shelf and searches without results are simply blank.

**Consequences:** The first thing a new user sees is a warning to refill their supply and a heading with nothing below it, but no hint on how to start.

**Solution:** Show a `ContentUnavailableView` with an "Add Coffee" button, and use `ContentUnavailableView.search` for searches. Show the warning and the heading only if they have content.

### Q10. The amount left can be higher than the total

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. The page shows the amount after the last refill, including beans kept from before. Refills before 15 November 2026 did not update the stored refill date, so the date of the newest refill is used instead.

**Where:** [`CoffeeDetailsHeaderView.swift:26`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsHeaderView.swift#L26), [`CoffeeModel.swift:44-46`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/CoffeeModel.swift#L44-L46), [`RefillBeans.swift:20-24`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Coffee/RefillBeans.swift#L20-L24)

**Problem:** The total shown is only the size of the last refill. Beans that were kept from before are not included.

**Consequences:** With 100 g left and a refill of 250 g, the page shows "350 / 250 g". Keeping old beans is the default, so this happens easily.

**Solution:** Show the amount after the last refill. `SupplyLevel` already calculates it as the amount left plus the grams used since.

### Q11. The recipe form can warn about a duplicate before anything is selected

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. Duplicates are checked only once both a brewer and a grinder are selected.

**Where:** [`CoffeeModel.swift:26-30`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/CoffeeModel.swift#L26-L30), [`RecipeFormView.swift:63-65`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormView.swift#L63-L65)

**Problem:** Two missing values count as equal. A recipe whose brewer and grinder were both deleted therefore matches an empty form.

**Consequences:** "New Recipe" opens with the message that a recipe for this brewer and grinder already exists.

**Solution:** Check for duplicates only when both a brewer and a grinder are selected.

### Q12. Switching a grinder to stepped keeps a hidden decimal

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. Turning off "stepless" rounds the starting point. Decimals that are already stored for stepped grinders are rounded when they are read.

**Where:** [`EquipmentFormView.swift:45-52`](../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L45-L52), [`RecipeFormContent.swift:59-63`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L59-L63)

**Problem:** Turning off "stepless" hides the decimal but does not remove it.

**Consequences:** A starting point of 12.5 is displayed as "12" and saved as 12.5. A new recipe then suggests 13.

**Solution:** Round the value when the setting or the grinder changes.

### Q13. "Espresso Maschine" is still visible, and searching for "machine" fails

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. The picker shows the corrected name, and the search matches it as well.

**Where:** [`EquipmentFormView.swift:40`](../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L40), [`EquipmentModel.swift:66`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/EquipmentModel.swift#L66)

**Problem:** The typo is corrected in `EquipmentType.description`, but the type picker and the search still use the stored value.

**Consequences:** Users see the misspelled name in the form. Searching for "Espresso Machine", as shown elsewhere, does not match by type.

**Solution:** Use `description` in the picker. In the search, also include the types whose `description` contains the term.

### Q14. The first bar in the month view covers only part of a week

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. The month starts at the beginning of the week 30 days ago, so it covers 30 to 36 days.

**Where:** [`BrewStatistics.swift:67-68`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/BrewStatistics.swift#L67-L68)

**Problem:** The month period covers 30 days, but its charts group by calendar week. The first week is therefore usually incomplete.

**Consequences:** The first bar is often too low, which looks like a week with less coffee. The same problem was recently fixed for the year.

**Solution:** Start the period at the beginning of that week, or mark the bar as incomplete.

### Q15. Form logic is repeated

**Low** · Effort M · Confirmed in code

**Status:** ✅ Fixed. `RecipeDraft` and `CoffeeDraft` hold the form values, and deleting a recipe has one shared confirmation. Neither of the two `Brew` initializers was used, so both are removed. Rounding stays in the use cases.

**Where:** [`SetupRecipeView.swift`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/SetupRecipeView.swift), [`RecipeFormView.swift`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormView.swift), [`AddCoffeeModalView.swift`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/AddCoffeeModalView.swift), [`CoffeeEditView.swift`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeEditView.swift), [`BrewModel.swift:74-104`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/BrewModel.swift#L74-L104)

**Problem:** Two recipe forms share the same seven state values and request, and two coffee forms share the same validation. The alert for deleting a recipe exists twice, and `Brew` has two nearly identical initializers.

**Consequences:** Fixes such as A1, Q5 and Q12 have to be made in several places, and one is easily missed.

**Solution:** Add a small `RecipeDraft` struct that loads a recipe, validates and rounds. Do the same for coffee.

### Q16. Unused code

**Low** · Effort S · Confirmed by searching for callers

**Status:** ✅ Fixed. Everything listed is removed, along with a few helpers that nothing used afterwards.

**Problem:** These are not used by the app:

- **Views:** `BrewTasteDistributionChartView`, `RefillHistoryChartView`, `stretchy()`
- **Navigation and alerts:** `navigateToRoot()`, `pop(count:)`, `AlertCoordinator.show(title:message:)`
- **Use cases and repositories:** `UpdateBrew`, `DeleteMaintenanceTemplate`, and `fetchAll()` and `findById(_:)`, which only tests call
- **Previews and tests:** `PreviewUseCaseEnvironment`, the first `SampleDataFactory`, the empty template test in `coffee_journey_tests.swift:12`

**Consequences:** Unused code still has to be read and kept compiling, and some of it has bugs that would appear once it is used (see A9).

**Solution:** Delete what has no planned use. Git keeps it.

### Q17. Small inconsistencies

**Low** · Effort S each · Confirmed in code

**Status:** ✅ Fixed. All seven points.

| Problem | Consequence | Solution |
| --- | --- | --- |
| Failed deletes and fetches have an empty message ([`PersistenceError.swift:23-26`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/PersistenceError.swift#L23-L26)) | The alert does not explain anything | Add a description |
| "Calibrate Recipe" is offered for brews without a recipe ([`BrewHistoryView.swift:143-157`](../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L143-L157)) | Tapping it does nothing | Hide the action |
| Some numbers use fixed formats ([`CoffeeFormView.swift:57`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L57), [`ConfirmEmptyingModalView.swift:33`](../coffee-journey/coffee-journey/Views/Coffee/ConfirmEmptyingModalView.swift#L33)) | "135,8 g → 0.0 g" mixes two decimal separators | Use `FormatStyle` as elsewhere |
| Opening maintenance for the first time saves an empty checklist ([`EquipmentDetailsView.swift:92`](../coffee-journey/coffee-journey/Views/Equipment/Details/EquipmentDetailsView.swift#L92)) | It stays even if the user cancels | Create it when it is first saved |
| Completed steps are read from an unsorted relationship ([`MaintenanceView.swift:92-97`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceView.swift#L92-L97)) | The history may list them in a random order | Use `orderedSteps` |
| Refills accept 0 g and roast dates in the future ([`RefillBeansModalView.swift:28-32`](../coffee-journey/coffee-journey/Views/Coffee/RefillBeansModalView.swift#L28-L32)) | Bean age can be negative | Limit both inputs |
| The file is named `CreateEquipement.swift`, the property `twoWeekAgo` | Harder to find by search | Rename them |

---

## Performance

The impact in the findings is estimated for one person logging a few brews a day over several years, so about 1,000 to 5,000 brews. The exported data has 358 brews, and at that size none of this should be noticeable.

The times in the status lines were measured on 25 December 2026 with an optimized build in the iPhone 17 simulator on a Mac. An iPhone is probably slower.

### P1. The Stats tab loads every brew and calculates everything while drawing

**Medium** · Effort M · Confirmed in code, duration not measured

**Status:** ✅ Fixed. The queries load only the selected period, and each brew is read once. At 5,000 brews, "All" went from 195 to 100 ms and "Month" from 45 to 9 ms. Calculating in the background was not needed.

**Where:** [`StatsView.swift:12-24`](../coffee-journey/coffee-journey/Views/Stats/StatsView.swift#L12-L24), [`BrewStatistics.swift:42-57`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/BrewStatistics.swift#L42-L57), [`BrewStatistics.swift:372-374`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/BrewStatistics.swift#L372-L374)

**Problem:** The queries have no filter, so even "Week" loads the complete history. `BrewStatistics` then goes through the brews many times, on the main thread, inside `body`. It also follows the links to coffees and recipes, which may each cause another fetch.

**Consequences:** The cost grows with the number of brews. At several thousand, opening the tab or switching to "All" could visibly stall, and it could become High near 5,000.

**Solution:**

1. Move the queries into a child view that receives the period and filters by date in the store. This fits ADR 0002.
2. Copy each brew once into a small struct, and aggregate those in a single pass.
3. If "All" is still slow, calculate from these structs in the background.

### P2. Each shelf row loads the coffee's full brew history

**Medium** · Effort M · Confirmed in code, duration not measured

**Status:** ✅ Fixed differently. Most of the time went into sorting, which read each date many times. Reading it once brought a row with 1,000 brews from 31 to 10 ms, and one with 200 brews from 5 to 2 ms. Separate queries per row were not needed.

**Where:** [`CoffeeShelfEntryView.swift:24`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L24), [`CoffeeShelfEntryView.swift:88`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L88), [`SupplyForecast.swift:19`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/SupplyForecast.swift#L19), [`SupplyLevel.swift:17-20`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/SupplyLevel.swift#L17-L20)

**Problem:** A row needs the last five brews and those since the last refill. It loads all of them and sorts them.

**Consequences:** This is fine for coffees with 20 to 50 brews. A house coffee that has been refilled for years could have over 1,000, all loaded on the first screen at launch and again after each brew.

**Solution:** Move the supply part into its own view with two limited queries: the newest five brews (`fetchLimit`), and the brews with `date >= lastRefill`. Both projections can stay as they are.

### P3. Selecting a brew in the dialing-in chart rebuilds both charts

**Medium** · Effort M · Rebuild confirmed in code, dropped frames not measured

**Status:** ✅ Fixed. The impact was higher than estimated: with 300 brews, every finger movement took 131 ms. Now the chart only changes when another brew is selected, which takes about 20 ms regardless of the number of brews.

**Where:** [`DialingInChartView.swift:19`](../coffee-journey/coffee-journey/Views/Coffee/Charts/DialingInChartView.swift#L19), [`DialingInChartView.swift:138-178`](../coffee-journey/coffee-journey/Views/Coffee/Charts/DialingInChartView.swift#L138-L178)

**Problem:** The selection is a decimal number that changes with every finger movement, even within the same brew. Each change recreates all marks in both charts, including brews outside the visible 15.

**Consequences:** With around 30 brews per recipe this should be smooth. With 300 or more, dragging could stutter.

**Solution:** Store the selected brew number as an `Int` and update it only when it changes. Draw the selection line in a separate overlay. If profiling still shows a problem, pass only the brews near the visible area.

### P4. Detail pages recalculate their charts for unrelated changes

**Medium** · Effort S · Confirmed in code

**Status:** ✅ Fixed. Confirmed by counting: scrolling past the heading three times recalculated the chart three times, now not at all.

**Where:** [`RecipeDetailsView.swift:21-30`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeDetailsView.swift#L21-L30), [`RecipeDetailsView.swift:114-118`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeDetailsView.swift#L114-L118), [`CoffeeDetailsView.swift:44`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L44), [`DialingInProgress.swift:29-54`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/DialingInProgress.swift#L29-L54)

**Problem:** On the recipe page, scrolling past the heading or opening the delete alert runs the whole `body` again. It sorts all brews twice and rebuilds the chart data. The coffee page does the same when its delete alert opens.

**Consequences:** The work happens in the middle of a scroll. From a few hundred brews per recipe, it could show as a small hitch.

**Solution:** Move the chart, the recent brews and the header into their own views that receive only the coffee and the recipe. The scroll state then no longer affects them.

### P5. Opening a sheet or alert may rebuild all tabs

**Low** · Effort S · Likely

**Status:** ✅ Fixed. Confirmed by counting: every sheet rebuilt the tabs when opening and closing, now not at all.

**Where:** [`SheetCoordinatorView.swift:19-24`](../coffee-journey/coffee-journey/Presentation/SheetCoordinatorView.swift#L19-L24), [`AlertCoordinatorView.swift:17-22`](../coffee-journey/coffee-journey/Presentation/AlertCoordinatorView.swift#L17-L22)

**Problem:** Both wrappers store their content as a closure and call it in `body`. Each sheet or alert change creates the `TabView` and its three tabs again.

**Consequences:** If SwiftUI treats the new views as changed, every sheet also repeats the Stats calculation from P1.

**Solution:** Call the closure once in the initializer and store the result. Check the effect with `Self._printChanges()`.

```swift
private let content: Content
init(@ViewBuilder content: () -> Content) { self.content = content() }
```

### P6. "Show All Coffees" creates every row at once

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. The list is its own view, so expanding it leaves the chart alone. A separate page for long lists was not added.

**Where:** [`ConsumptionSection.swift:79-91`](../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L79-L91)

**Problem:** The list is a plain `VStack`, and its expanded state is in the same view as the consumption chart.

**Consequences:** With 20 coffees this is fine. With 100 or more, the tap could drop frames, because all rows and the chart are updated in one animation.

**Solution:** Move the list and its state into a separate view. For long lists, open a page with a real `List`.

### P7. The duplicate check queries the store while typing

**Low** · Effort S · Confirmed in code

**Status:** ✅ Fixed. The check runs only when the name or roaster changes.

**Where:** [`AddCoffeeModalView.swift:92-99`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/AddCoffeeModalView.swift#L92-L99), [`CoffeeEditView.swift:59-66`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeEditView.swift#L59-L66)

**Problem:** `isDuplicate` runs a fetch each time it is read, usually twice per update. This includes typing in the notes, which cannot change the result.

**Consequences:** Probably not noticeable with up to 200 coffees, but unnecessary.

**Solution:** Store the result in `@State` and update it when the name or roaster changes.

### P8. Migrations block the launch

**Low** · Effort S to measure · Confirmed in code, duration not measured

**Status:** ➡️ Moved to the [schema tasks](tasks/schema-changes.md#p8-measure-how-long-the-migration-blocks-the-launch).

**Where:** [`coffee_journeyApp.swift:23-25`](../coffee-journey/coffee-journey/coffee_journeyApp.swift#L23-L25)

**Problem:** The store is opened and migrated before the first screen can appear.

**Consequences:** Current migrations should be quick. A future one that changes every brew, such as those suggested in A2 and Q3, could make the launch noticeably longer.

**Solution:** Nothing now. Measure the next custom migration with about 5,000 brews, and show a loading screen if it is slow.

### Worth profiling

Q1 has to be fixed first, because profiling uses a Release build. Use about 5,000 brews and one coffee with at least 1,000 of them.

1. **Stats:** open the tab, switch from Month to All, then save a brew.
2. **Shelf:** launch the app, then save a brew for the large coffee.
3. **Recipe page:** scroll past the heading and drag across the chart with 300 and 1,000 brews.

---

## Accessibility

Contrast ratios were calculated from the colour assets, using white and `#1C1C1E` as cell backgrounds. WCAG asks for at least 4.5:1 for normal text and 3:1 for graphics.

### X1. The rating sliders cannot be used at the largest text size

**High** · WCAG 1.4.4 · Effort S · Reproduced

**Status:** ✅ Fixed. At accessibility sizes, the labels are below a slider with full width.

**Where:** [`BrewRatingFormView.swift:13`](../coffee-journey/coffee-journey/Views/Coffee/BrewRatingFormView.swift#L13), [`BrewRatingFormView.swift:38-52`](../coffee-journey/coffee-journey/Views/Coffee/BrewRatingFormView.swift#L38-L52)

**Problem:** The labels at both ends of each slider grow with the text size and take the space of the slider itself. At the largest size, the slider is 3.8 points wide, compared with 196 at the normal size.

**Consequences:** People who need the largest text cannot rate taste or clarity. The brew is saved with the default of 3 for both, so their charts are wrong too.

**Solution:** At accessibility sizes, put the labels in a row below a slider with full width. `RangeBar` already switches its layout this way.

### X2. The taste and clarity sliders do not say what the rating means

**Medium** · WCAG 1.3.1, 3.3.2 · Effort S · Reproduced in the accessibility hierarchy

**Status:** ✅ Fixed. The name and level are shown above each slider, and VoiceOver reads the level.

**Where:** [`BrewRatingFormView.swift:38-52`](../coffee-journey/coffee-journey/Views/Coffee/BrewRatingFormView.swift#L38-L52)

**Problem:** The sliders report the value "3", not "Balanced". The names of the five levels appear nowhere on this page. The titles "Taste" and "Clarity" are not visible either, because iOS does not draw slider labels.

**Consequences:** VoiceOver users hear a number without a scale. Everyone else sees two sliders without names and has to guess what the middle positions mean.

**Solution:** Show the name and the current level above each slider, and report the level to VoiceOver:

```swift
let level = BrewTaste(rawValue: Int(taste))?.description ?? ""
LabeledContent("Taste", value: level).accessibilityHidden(true)
Slider(…) { Text("Taste") } …
    .accessibilityValue(level)
```

### X3. Brew values can only be changed in small steps

**Medium** · HIG: Accessibility · Effort M · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x3-type-brew-values-instead-of-only-stepping).

**Where:** [`BrewParameterFormView.swift:42-67`](../coffee-journey/coffee-journey/Views/Coffee/BrewParameterFormView.swift#L42-L67), [`RecipeFormContent.swift:72-96`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L72-L96), [`RefillBeansModalView.swift:28`](../coffee-journey/coffee-journey/Views/Coffee/RefillBeansModalView.swift#L28), [`CoffeeFormView.swift:46`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L46)

**Problem:** Steppers are the only input. Changing the output from 36.0 to 40.0 g takes 40 steps.

**Consequences:** People using Switch Control, Voice Control or VoiceOver repeat the same action dozens of times per brew. Holding the button helps only those who can. It is tedious for everyone else too.

**Solution:** Add a number field next to each stepper, with a Done button on the keyboard, and limit the value to the valid range.

### X4. The maintenance sheet has no close button

**Medium** · HIG: Sheets · Effort S · Reproduced

**Status:** ✅ Fixed. Close is on the left, Edit on the right.

**Where:** [`MaintenanceView.swift:52-59`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceView.swift#L52-L59)

**Problem:** The only buttons are Edit and a "Complete Maintenance" button that is disabled until a step is checked. Swiping down is the only other way out.

**Consequences:** People who cannot swipe reliably, or who use a keyboard or Switch Control, can get stuck. A new, empty checklist shows no visible exit at all.

**Solution:** Add a close button (`Button(role: .close)`) as the cancellation action and move Edit to the other side.

### X5. Checklist steps do not report whether they are done

**Medium** · WCAG 4.1.2 · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x5-say-whether-a-checklist-step-is-done).

**Where:** [`ChecklistRow.swift:18-38`](../coffee-journey/coffee-journey/Views/Components/ChecklistRow.swift#L18-L38)

**Problem:** The row is a plain button. Only its symbol, colour and strikethrough show the state.

**Consequences:** VoiceOver does not announce it as a switch, and users may not hear whether a step is done.

**Solution:** Hide the symbol from VoiceOver, add the `.isToggle` trait and set the value to "Done" or "Not done".

### X6. Shelf rows leave out what their icons mean

**Medium** · WCAG 1.1.1 · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x6-say-what-the-icons-in-shelf-rows-mean).

**Where:** [`CoffeeShelfEntryView.swift:32`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L32), [`CoffeeShelfEntryView.swift:107-119`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L107-L119), [`EquipmentShelfEntryView.swift:29-32`](../coffee-journey/coffee-journey/Views/Equipment/EquipmentShelfEntryView.swift#L29-L32)

**Problem:** Whether beans are resting, at their peak or stale is shown only by a symbol and a colour, and the symbol is hidden from VoiceOver. The date and the percentage have no context either.

**Consequences:** VoiceOver users hear roughly "2 weeks ago, 180 g, 72 %", but not what the date refers to or that the beans are at their best.

**Solution:** Add labels such as "Roasted 2 weeks ago, at peak", "72 % of beans left" and "Last maintained 2 weeks ago".

### X7. The roast level is shown only by colour

**Medium** · WCAG 1.4.1 · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x7-show-the-roast-level-as-text).

**Where:** [`CoffeeBagIndicator.swift:24-36`](../coffee-journey/coffee-journey/Views/Components/CoffeeBagIndicator.swift#L24-L36), [`RoastCategory+Color.swift:12-14`](../coffee-journey/coffee-journey/Views/Components/RoastCategory+Color.swift#L12-L14), [`CoffeeDetailsHeaderView.swift:40-88`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsHeaderView.swift#L40-L88)

**Problem:** Light, medium and dark roasts differ only in the colour of the bag and background. The edit form is the only place that names the level.

**Consequences:** VoiceOver users do not get this information, and people with low vision or colour blindness have to compare browns. The light bag has a contrast of only 2.35:1 on white.

**Solution:** Add a "Roast" row to the coffee page, and include the level in the label of the shelf row.

### X8. Several animations ignore Reduce Motion

**Medium** · WCAG 2.3.3, own rule in the [architecture page](architecture.md) · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x8-respect-reduce-motion-in-all-animations).

**Where:** [`BrewDrinkModalView.swift:112`](../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L112), [`BrewDrinkModalView.swift:126`](../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L126), [`AddCoffeeModalView.swift:126`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/AddCoffeeModalView.swift#L126), [`MaintenanceTemplateForm.swift:73`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L73), [`MaintenanceTemplateForm.swift:130`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L130), [`ConsumptionSection.swift:86`](../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L86)

**Problem:** The project's helper only replaces `.animation(_:value:)`. These places call `withAnimation` directly and never check the setting.

**Consequences:** People with motion sensitivity get a full-width slide with every logged brew, although they turned such motion off.

**Solution:** Add a second helper that calls `withAnimation(reduceMotion ? nil : .default)`, and use it in all these places.

### X9. Several text colours are too faint

**Medium** · WCAG 1.4.3 · Effort M · Calculated

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x9-strengthen-faint-text-colours).

**Problem:** The roast date becomes *more* transparent the earlier it is in the fading phase. Other colours are too light for text in light mode.

| Where | Used for | Light | Dark |
| --- | --- | --- | --- |
| [`CoffeeShelfEntryView.swift:139`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L139) | Beans 35–44 days old | 1.8 | 2.1 |
| [`CoffeeShelfEntryView.swift:140`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L140) | 45–59 days | 2.2 | 2.6 |
| [`CoffeeShelfEntryView.swift:141`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L141) | 60–67 days | 3.4 | 4.2 |
| [`CoffeeShelfEntryView.swift:102`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L102) | Low supply, resting beans | 3.3 | 10.1 |
| [`MaintenanceTemplateForm.swift:35`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L35) | "New Step" | 2.2 | 8.4 |
| [`CoffeeFormView.swift:35`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L35), [`RecipeFormContent.swift:67`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L67) | Error messages | 3.6 | 5.0 |
| [`RangeBar.swift:69`](../coffee-journey/coffee-journey/Views/Components/RangeBar.swift#L69), [`RecipeRow.swift:22`](../coffee-journey/coffee-journey/Views/Components/RecipeRow.swift#L22) | Sweet spot sparkles | 1.5 | 12.1 |

**Consequences:** In bright light or with low vision, the age of fading beans is almost unreadable, although that is when it matters. Error messages are easy to miss.

**Solution:** Use `semanticNegative` at full strength (5.4 and 6.4) and let the symbol show the phase. Use it for errors too. Darken the warning colour in light mode, and use the accent colour for "New Step".

### X10. The app's colours ignore Increase Contrast

**Medium** · HIG: Color · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x10-support-increase-contrast).

**Where:** all seven colour sets in `Assets.xcassets`

**Problem:** The colours have a light and a dark version, but none for the Increase Contrast setting.

**Consequences:** People who turn the setting on see no improvement where they need it most. The accent colour stays at 4.7:1 and the warning colour at 3.3:1.

**Solution:** Add high-contrast versions with a ratio of about 7:1, and remove the background gradient when the setting is on.

### X11. Tables are split into many small VoiceOver stops

**Medium** · WCAG 1.3.1 · Effort S · Confirmed in code, exact number not tested

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x11-combine-tables-into-fewer-voiceover-stops).

**Where:** [`BrewHistoryView.swift:84-142`](../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L84-L142), [`BrewSummaryGrid.swift:29-36`](../coffee-journey/coffee-journey/Views/Components/BrewSummaryGrid.swift#L29-L36), [`ConfirmCalibrationModalView.swift:27-39`](../coffee-journey/coffee-journey/Views/Coffee/ConfirmCalibrationModalView.swift#L27-L39), [`CoffeeDetailsHeaderView.swift:41-87`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsHeaderView.swift#L41-L87), [`EquipmentHeaderView.swift:18-65`](../coffee-journey/coffee-journey/Views/Equipment/Details/EquipmentHeaderView.swift#L18-L65)

**Problem:** Labels, icons and values are separate elements. In the calibration sheet, nothing connects a value to its "Current" or "New" column.

**Consequences:** One brew in the history has an estimated 28 stops, so looking through ten brews takes hundreds of swipes. Comparing old and new recipe values depends on memory.

**Solution:** Combine each row into one element and hide its icons. Give calibration rows a full label, such as "Beans: currently 18.2 to 18.6 grams, new 18.4 grams".

### X12. Layouts do not adapt to large text

**Medium** · WCAG 1.4.4 · Effort M · Brew summary reproduced, others confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x12-adapt-layouts-to-large-text).

**Where:** [`BrewSummaryGrid.swift:13`](../coffee-journey/coffee-journey/Views/Components/BrewSummaryGrid.swift#L13), [`HighlightsSection.swift:113-120`](../coffee-journey/coffee-journey/Views/Stats/HighlightsSection.swift#L113-L120), [`ConsumptionSection.swift:101`](../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L101), [`CoffeeShelfEntryView.swift:65-79`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L65-L79), [`EquipmentShelfEntryView.swift:16-39`](../coffee-journey/coffee-journey/Views/Equipment/EquipmentShelfEntryView.swift#L16-L39)

**Problem:** Columns stay side by side, and some texts are limited to one line. Several charts have a fixed height.

**Consequences:** At the largest size, the brew summary breaks inside words ("Co/ffe/e") and icons overlap the text. Coffee names and titles in Stats are shortened.

**Solution:** Use one column at accessibility sizes, allow several lines there, and scale the chart heights as `DialingInChartView` does.

### X13. Confirmation sheets cut off their content at large text sizes

**Medium** · WCAG 1.4.4 · Effort S · Emptying reproduced, calibration likely

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x13-make-confirmation-sheets-readable-at-large-text-sizes).

**Where:** [`SheetCoordinatorView.swift:59-68`](../coffee-journey/coffee-journey/Presentation/SheetCoordinatorView.swift#L59-L68), [`ConfirmEmptyingModalView.swift:22`](../coffee-journey/coffee-journey/Views/Coffee/ConfirmEmptyingModalView.swift#L22), [`ConfirmCalibrationModalView.swift:21`](../coffee-journey/coffee-journey/Views/Coffee/ConfirmCalibrationModalView.swift#L21)

**Problem:** Both sheets have a single fixed height and do not scroll.

**Consequences:** The sheet for emptying a coffee shows "Bea… 13… → 0.…". Users confirm a change that they cannot read and cannot undo.

**Solution:** Put the content in a `ScrollView`, add `.large` as a second height, and stack the values at accessibility sizes.

### X14. Some brew actions exist only as swipes, and a full swipe deletes

**Medium** · WCAG 2.5.7, 3.3.4 · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x14-offer-brew-actions-without-swiping-and-ask-before-deleting).

**Where:** [`BrewHistoryView.swift:143-169`](../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L143-L169), [`MaintenanceTemplateForm.swift:29`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L29)

**Problem:** Calibrating from a brew and deleting a brew have no visible control. A full swipe deletes the brew at once, while coffees, recipes and equipment ask first. Maintenance steps can only be reordered by dragging.

**Consequences:** People may not find these actions or cannot perform them. Others delete a brew by accident, and the beans are not restored (see A4).

**Solution:** Add a context menu or menu button to each brew. Use `allowsFullSwipe: false` and ask before deleting. Offer an `EditButton` or "Move up" and "Move down" for the steps.

### X15. Forms do not explain why they cannot be saved

**Medium** · WCAG 3.3.1, 4.1.3 · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x15-explain-why-a-form-cant-be-saved).

**Where:** [`BrewDrinkModalView.swift:134`](../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L134), [`CoffeeFormView.swift:33-36`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L33-L36), [`RecipeFormContent.swift:65-68`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L65-L68), [`EquipmentFormView.swift:72`](../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L72)

**Problem:** Buttons are disabled without a reason, and required fields are not marked. If a coffee has no recipe, the brew sheet shows an empty picker and a disabled "Next". The duplicate message appears without being announced.

**Consequences:** Anyone who skips the recipe while adding a coffee reaches a dead end when brewing. VoiceOver users also have to search the form for the cause.

**Solution:** Show "Add a recipe first" with a button in the brew sheet. Mark required fields, and announce the duplicate message with `AccessibilityNotification.Announcement`.

### X16. The coffee rating slider is named after its value

**Low** · WCAG 4.1.2 · Effort S · Reproduced

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x16-name-the-rating-slider-rating).

**Where:** [`CoffeeFormView.swift:54-61`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L54-L61)

**Problem:** The slider's label is the number, for example "3.0", instead of "Rating".

**Consequences:** VoiceOver users hear a number without knowing what it is for. Voice Control users cannot say "Rating".

**Solution:** Use "Rating" as the label and "3.5 out of 5" as the accessibility value.

### X17. Steps and successful saves are not announced

**Low** · WCAG 4.1.3 · Effort S · Likely

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x17-announce-steps-and-successful-saves).

**Where:** [`BrewDrinkModalView.swift:122-194`](../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L122-L194), [`AddCoffeeModalView.swift:126`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/AddCoffeeModalView.swift#L126)

**Problem:** "Next" replaces the page without moving the VoiceOver focus. The thumbs buttons also save and close the sheet, but nothing says so.

**Consequences:** VoiceOver users may lose their place, or save before they have set the rating.

**Solution:** Move the focus with `@AccessibilityFocusState`, add the hint "Saves the brew" and announce "Brew saved".

### X18. Symbols and short units may be read out badly

**Low** · HIG: VoiceOver · Effort S · Speech not tested

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x18-speak-symbols-and-short-units-properly).

**Where:** [`RecipeRow.swift:44-51`](../coffee-journey/coffee-journey/Views/Components/RecipeRow.swift#L44-L51), [`CoffeeDetailsHeaderView.swift:26-32`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsHeaderView.swift#L26-L32), [`CoffeeShelfEntryView.swift:100`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L100), [`FormattedValueText.swift:33`](../coffee-journey/coffee-journey/Views/Components/FormattedValueText.swift#L33)

**Problem:** Arrows, tildes, slashes and ratios are used in place of words, as in `18 g → 36 g · 1:2.0`.

**Consequences:** VoiceOver may say "right arrow" or read the ratio as a time.

**Solution:** Add spoken labels, for example "18 grams in, 36 grams out, ratio 1 to 2".

### X19. Some headings are not marked as headings

**Low** · WCAG 1.3.1 · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x19-mark-headings-as-headings).

**Where:** [`CoffeeDetailsView.swift:51`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L51), [`CoffeeDetailsView.swift:100`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L100), [`EquipmentDetailsView.swift:31`](../coffee-journey/coffee-journey/Views/Equipment/Details/EquipmentDetailsView.swift#L31), [`StatsSection.swift:49`](../coffee-journey/coffee-journey/Views/Stats/StatsSection.swift#L49)

**Problem:** These texts look like headings but do not have the heading trait.

**Consequences:** VoiceOver users cannot jump between the sections.

**Solution:** Add `.accessibilityAddTraits(.isHeader)`.

### X20. Some buttons are too small

**Low** · HIG: 44 pt · Effort S · Likely, estimated from font sizes

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x20-enlarge-small-buttons).

**Where:** [`ChecklistRow.swift:18-38`](../coffee-journey/coffee-journey/Views/Components/ChecklistRow.swift#L18-L38), [`CoffeeDetailsView.swift:58`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L58), [`ConsumptionSection.swift:85-91`](../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L85-L91)

**Problem:** Their touch area is only about one line of text high.

**Consequences:** People with limited dexterity miss them. In the checklist, the empty space beside a step may not react.

**Solution:** Set a minimum height of 44 points and add `.contentShape(.rect)`.

### X21. Charts rely on faint or similar colours

**Low** · WCAG 1.4.1, 1.4.11 · Effort M · Contrast calculated

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x21-make-chart-colours-easier-to-tell-apart).

**Where:** [`ConsumptionSection.swift:46`](../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L46), [`BeanAgeChartView.swift:70-71`](../coffee-journey/coffee-journey/Views/Coffee/Charts/BeanAgeChartView.swift#L70-L71), [`DialingInChartView.swift:76`](../coffee-journey/coffee-journey/Views/Coffee/Charts/DialingInChartView.swift#L76)

**Problem:** The "Bought" bars have a contrast of 1.7:1. The colours for good and bad brews in "Best by Bean Age" differ by only 1.6:1 in light mode. The spoken text of the dialing-in chart leaves out the date.

**Consequences:** People with low vision or colour blindness may not see the bars or tell them apart.

**Solution:** Use a darker grey for "Bought". Separate good and bad with a gap or pattern. Add the date and a one-sentence summary to the dialing-in chart.

### X22. Some controls have misleading names

**Low** · WCAG 2.4.6 · Effort S · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x22-give-controls-clear-names).

**Where:** [`EquipmentDetailsView.swift:61-65`](../coffee-journey/coffee-journey/Views/Equipment/Details/EquipmentDetailsView.swift#L61-L65), [`MaintenanceView.swift:50`](../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceView.swift#L50), [`EquipmentFormView.swift:57`](../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L57), [`CoffeeFormView.swift:67`](../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L67)

**Problem:** "Add Maintenance" either creates a checklist or opens it. The checklist itself is titled "Maintenance Template". The notes field for equipment is called "Tasting notes, brew methods, etc.", and field names disappear once text is entered.

**Consequences:** Users cannot tell what the button will do. "Tap Notes" does not work in Voice Control.

**Solution:** Use "Set Up Maintenance" and "Log Maintenance". Name the field "Notes", use `prompt:` for the example, and add visible labels to the text fields.

### X23. The app is locked to portrait

**Low** · WCAG 1.3.4 · Effort M · Confirmed in code

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#x23-allow-landscape).

**Where:** [`project.pbxproj:401`](../coffee-journey/coffee-journey.xcodeproj/project.pbxproj#L401)

**Problem:** iPhones only get the portrait orientation, although the Stats page already supports wide layouts.

**Consequences:** People whose phone is mounted sideways, for example on a wheelchair, cannot rotate the app.

**Solution:** Allow landscape, then test the sheets, whose heights are a share of the screen.

### Still to test on a device

➡️ Moved to the [accessibility tasks](tasks/accessibility.md#4-test-on-a-real-iphone).

- How VoiceOver reads the steppers, units, ratios and charts, and where the focus goes after "Next" and after a sheet closes.
- Logging a complete brew with Voice Control and with Switch Control.
- The contrast of text on glass and materials, such as the thumbs buttons in dark mode.
- Whether the keyboard can be closed from the notes fields.

---

## Newer Swift and SwiftUI features

The app already targets iOS 27.3 and uses most new features well. All suggestions below were checked against the iOS 27.3 SDK. None needs a new schema version, and none conflicts with an accepted ADR. M4 to M7 and the new trait in M8 were also tried in a copy of the project, where all 162 tests still passed.

### M1. Coordinate the recipe swipe actions on the coffee page

**Medium** · iOS 27.0 · Effort S · Reproduced in a sample app

**Status:** ✅ Fixed. The page uses `.swipeActionsContainer()`.

**Where:** [`CoffeeDetailsView.swift:34`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L34), [`CoffeeDetailsView.swift:79`](../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L79)

**Problem:** The recipe rows are in a `ScrollView`, where swipe actions are not coordinated automatically.

**Consequences:** Several rows can stay open at the same time, and tapping elsewhere does not close them. The full recipe list behaves differently, because it is a `List`.

**Solution:** Add `.swipeActionsContainer()` to the `ScrollView`.

### M2. Show the recipe title once the heading is really gone

**Medium** · iOS 18.0 · Effort S · Reproduced in a sample app

**Status:** ➡️ Moved to the [accessibility tasks](tasks/accessibility.md#m2-show-the-recipe-title-once-the-heading-is-really-gone).

**Where:** [`RecipeDetailsView.swift:114-118`](../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeDetailsView.swift#L114-L118)

**Problem:** The title appears in the bar after a fixed 60 points of scrolling, but the heading's height varies with its length and the text size.

**Consequences:** A heading with two lines is about 123 points high. The title therefore appears twice while half of the heading is still visible.

**Solution:** Observe the heading itself, then check fast scrolling on the page. This works well together with P4.

```swift
.onScrollVisibilityChange(threshold: 0.01) { isHeaderScrolledAway = !$0 }
```

### M3. Let the rating sliders fill from the centre

**Low** · iOS 26.0 · Effort S · Reproduced in a sample app

**Status:** ✅ Fixed. Done together with X1 and X2.

**Where:** [`BrewRatingFormView.swift:38-52`](../coffee-journey/coffee-journey/Views/Coffee/BrewRatingFormView.swift#L38-L52)

**Problem:** Both scales run from one fault to another, with the best result in the middle. The slider fills from the left, as if it measured an amount.

**Consequences:** A balanced brew looks half full, and a sour one looks nearly empty.

**Solution:** Pass `neutralValue: 3` to the slider. The fill then shows how far the brew is from balanced, and in which direction. This changes the design, so it is your decision. Combine it with X1 and X2.

### M4. Use the new item-based alert

**Low** · iOS 27.0 · Effort S

**Status:** ✅ Fixed.

**Where:** [`AlertCoordinatorView.swift:24-34`](../coffee-journey/coffee-journey/Presentation/AlertCoordinatorView.swift#L24-L34)

**Problem:** A handwritten binding translates "there is an alert" into true or false.

**Consequences:** More code than necessary, and an empty fallback text.

**Solution:** Use `.alert(_:item:actions:message:)` with `$alertCoordinator.activeAlert`.

### M5. Exclude the edited coffee in the query

**Low** · iOS 17.0 · Effort S

**Status:** ✅ Fixed. The query excludes the edited coffee and only counts.

**Where:** [`CoffeeRepository.swift:31-38`](../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/CoffeeRepository.swift#L31-L38)

**Problem:** A comment says that an identifier cannot be used in a `#Predicate`. That is not correct, and `BrewHistoryView` already does it.

**Consequences:** The comment misleads future changes, and coffees are loaded only to be filtered afterwards.

**Solution:** Compare `persistentModelID` in the predicate and use `fetchCount`. The case without an excluded coffee needs its own predicate. At the very least, correct the comment.

### M6. Build the tests with the same Swift settings as the app

**Low** · Swift 6.2 · Effort S

**Status:** ✅ Fixed. All 22 annotations are removed.

**Where:** [`project.pbxproj:230`](../coffee-journey/coffee-journey.xcodeproj/project.pbxproj#L230), [`project.pbxproj:257`](../coffee-journey/coffee-journey.xcodeproj/project.pbxproj#L257)

**Problem:** The app uses Swift 6 and runs on the main actor by default. The tests use Swift 5 mode without that default.

**Consequences:** Every test suite needs its own `@MainActor`, and the compiler does not report unsafe concurrency in tests.

**Solution:** Set `SWIFT_VERSION = 6.0` and `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` for the test target, and remove the 16 annotations.

### M7. Use `@Entry` for the two namespace keys

**Low** · Effort S

**Status:** ✅ Fixed.

**Where:** [`ZoomTransition.swift:24-42`](../coffee-journey/coffee-journey/Presentation/ZoomTransition.swift#L24-L42)

**Problem:** Two optional environment values need about 18 lines of boilerplate.

**Consequences:** Only extra code to read.

**Solution:** Replace them with two `@Entry` lines. Keep the existing form for the router and the coordinators, because `@Entry` would create a new object each time the default is read.

### M8. Shorten the preview setup

**Low** · iOS 18.0 · Effort S

**Status:** ✅ Fixed. Previews use `traits: .sampleData`.

**Where:** [`PreviewUsecaseEnvironment.swift`](../coffee-journey/coffee-journey/PreviewContent/PreviewUsecaseEnvironment.swift)

**Problem:** `#Preview(traits: .modifier(SampleDataModifier()))` is repeated in more than 25 places.

**Consequences:** Visual noise, and many places to change.

**Solution:** Add a `.sampleData` trait. Every preview needs an edit for Q1 anyway, so do both together.

```swift
extension PreviewTrait where T == Preview.ViewTraits {
    static var sampleData: Self { .modifier(SampleDataModifier()) }
}
```

### M9. Combine tests that differ only in their input

**Low** · Effort S

**Status:** ✅ Fixed. Eight tests became two with arguments.

**Where:** [`CoffeeRepositoryTests.swift:174-227`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/Persistence/CoffeeRepositoryTests.swift#L174-L227), [`RecipeUseCasesTests.swift:416-438`](../coffee-journey/CoffeeCore/Tests/CoffeeCoreTests/UseCases/RecipeUseCasesTests.swift#L416-L438)

**Problem:** Several tests repeat the same body with different values.

**Consequences:** Every new case means copying a whole test.

**Solution:** Use `@Test(arguments:)`, as the freshness tests already do.

### Considered, but not worth it

| Feature | Reason |
| --- | --- |
| `#Index` and `#Unique` in SwiftData | Both need a new schema version. The data is small, and `#Unique` silently replaces duplicates |
| `ResultsObserver` | Moves reads out of the views, against ADR 0002 |
| `@Environment(Router.self)` | Crashes if the object is missing, while ADR 0006 accepts a silent default |
| `reorderable()` | `onMove` already works in the maintenance list |
| Vectorized chart plots | The marks are styled individually and few today. Reconsider only if profiling P3 shows a need |
| Typed throws | The use cases throw several kinds of errors, and the alerts accept any |
| String Catalogs | Useful once a second language is planned |

---

## What works well

- **Transactions:** a failed brew restores the coffee, recipe, equipment and relationships in memory, and the next brew saves normally.
- **Migrations:** every schema version has its own model classes. A trial store from version 1 reached version 6 with its brews intact.
- **Separation of reads and writes:** no view saves, inserts or deletes data directly.
- **Statistics:** `BrewStatistics` receives the date and calendar, avoids division by zero and is well tested.
- **Confirmation of success:** haptics play and sheets close only after a successful save, and errors appear above the sheet that caused them.
- **Accessibility in components:** `RangeBar` and `DialingInChartView` adapt to large text and have good VoiceOver texts. They are good models for X1, X11 and X12.

## Checked and ruled out

- **An old page staying open after selecting another coffee:** tested with a recipe page on an unfolded iPhone Duo. The detail column changed correctly.
- **Deleted models in navigation:** all delete actions leave or clear the affected page.
- **Crashes from invalid ranges:** no way was found to store a minimum above the maximum.
- **Sample data in the released app:** all of it is limited to debug builds.
- **Search while typing:** at most a few hundred items, so a delay is not needed.
- **Missing button labels:** all icon buttons have a text label for VoiceOver.

## How this review was done

Five reviewers each covered one area by reading the code. Their findings were then merged, and duplicates and unsupported claims were removed. No app code was changed.

These checks were run:

- **Debug build and tests** on an iPhone 18 Pro simulator with iOS 27.3: no compiler warnings, 162 of 162 tests passed. They cover 17 % of the app's lines, mostly below the views, which is where the use cases, projections and persistence are.
- **Release build:** failed (Q1).
- **App in the simulator** with sample data: empty launch, switching tabs, double tap, largest text size, and the foldable layout.
- **Core code outside the app:** several architecture findings were reproduced by running the models and use cases in a separate program on macOS.
- **Calculations:** contrast ratios, stepper rounding and the bean ages in the exported data.

Not covered: profiling, testing on a physical device, and listening to VoiceOver.
