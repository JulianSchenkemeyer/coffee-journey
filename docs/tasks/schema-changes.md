# Schema tasks

Open findings from the [code review](../code-review.md) that need a new schema version, checked against the code on 26 December 2026, and changes noted since then. The current version is `SchemaV6`.

A2 and A9 store the equipment on a record, so that the record still makes sense after its recipe or equipment is gone. Together with the identifier for equipment, they can share one new version, which means only one migration for users.

## Before starting

- [ ] Decide what to store: a link to the equipment, its name, or both. A link shows a later renaming but is lost when the equipment is deleted. A name stays readable.
- [ ] Propose an ADR. The change is hard to reverse and extends [ADR 0001](../decisions/0001-identify-recipes-by-equipment-pair.md) and [ADR 0009](../decisions/0009-fix-a-recipes-equipment-after-creation.md).
- [ ] Follow the steps for changing a stored property in the [architecture page](../architecture.md#persistence).

## Tasks

### A2: Store the equipment on each brew

**High, now less urgent · Effort L** · Review: [A2](../code-review.md#a2-changing-a-recipes-equipment-rewrites-its-brew-history)

**Where:** [`SchemaV6.swift:46`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L46), [`BrewHistoryView.swift:87`](../../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L87), [`BrewModel.swift:72`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/BrewModel.swift#L72), [`BrewStatistics.swift:413`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Models/Projections/BrewStatistics.swift#L413), [`DeleteBrew.swift:27`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Brew/DeleteBrew.swift#L27)

**Problem:** A brew does not store which equipment was used. It looks it up through its recipe. Since ADR 0009, a recipe can no longer change its equipment, so the history is safe from edits. Deleting still loses information:

- After a recipe is deleted, its brews show "Unknown Equipment", and a stepless grind of 12.5 loses its decimal.
- The favourite equipment in Stats leaves these brews out.
- Deleting such a brew no longer lowers the uses of its equipment.
- After equipment is deleted, all brews with it lose its name.

- [ ] Store the brewer, grinder and grind precision on each brew.
- [ ] Fill them for existing brews from their current recipe in a custom migration. Brews whose recipe or equipment is already gone stay without.
- [ ] Use the stored values in the brew history, in Stats and when deleting a brew.
- [ ] Add a migration test.

### A9: Store the equipment on each maintenance entry

**Low · Effort M** · Review: [A9](../code-review.md#a9-maintenance-history-does-not-say-which-equipment-it-belongs-to)

**Where:** [`SchemaV6.swift:253-269`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/Persistence/Schema/SchemaV6.swift#L253-L269), [`PerformMaintenance.swift:20-30`](../../coffee-journey/CoffeeCore/Sources/CoffeeCore/UseCases/Equipment/PerformMaintenance.swift#L20-L30)

**Problem:** A completed maintenance links only to its checklist. It is deliberately kept when the equipment is deleted, but then nothing says what it belonged to. The equipment page shows this history through the checklist, so entries disappear from the app once their equipment is deleted.

- [ ] Store the equipment and its name on each entry.
- [ ] Fill them for existing entries through their checklist. Entries whose checklist is already gone stay without.
- [ ] Add a migration test.
- [ ] Do this before building a screen for the maintenance history of all equipment. The history on the equipment page doesn't need it, because the page is gone once the equipment is deleted.

### Identify equipment in widgets and links

**Medium · Effort M** · Noted on 2 January 2027 for the [Machine Care widget](../plans/MachineCareWidget.md#step-0-decide)

**Problem:** The widget stores the chosen equipment by its name, and its link uses the name too. After renaming the equipment, the widget is empty until it is configured again. Equipment with the same name can't be told apart.

- [ ] Add an identifier to `Equipment`, such as a `UUID`, and fill it for existing equipment in the migration. Each one needs its own value.
- [ ] Use it in the widget and in `AppLink` instead of the name.
- [ ] Decide what happens to widgets that still have a name stored. Finding the equipment by its name once more would keep them working.
- [ ] Consider the same for coffees, whose links use the roaster and name.
- [ ] Add a migration test.

### P8: Measure how long the migration blocks the launch

**Low · Effort S** · Review: [P8](../code-review.md#p8-migrations-block-the-launch)

**Where:** [`coffee_journeyApp.swift:19-21`](../../coffee-journey/coffee-journey/coffee_journeyApp.swift#L19-L21), [`coffee_journeyApp.swift:49-51`](../../coffee-journey/coffee-journey/coffee_journeyApp.swift#L49-L51)

**Problem:** The store is opened and migrated before the first screen can appear. The current migrations should be quick, but filling a value on every brew could take noticeably longer. The store is also copied before each migration ([ADR 0010](../decisions/0010-copy-the-store-before-migrating.md)).

- [ ] Measure the migration for A2 with about 5,000 brews.
- [ ] Show a loading screen if it is slow.
