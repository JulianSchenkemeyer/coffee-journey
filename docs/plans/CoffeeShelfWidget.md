# Coffee Shelf Widget

Build the Home Screen widget described in [Coffee Shelf](../widgets.md#coffee-shelf): see which beans are there, how much is left and what to use up first.

The steps are ordered so that the app builds and works after each one. Use atomic commits: each one contains a single change that makes sense by itself, so a step can have several.

**Not in this plan:**

- **Brewing or refilling from the widget:** a tap opens the page of the coffee, and everything else happens there.
- **Coffees that are used up:** the widget only shows what is in the containers.

No step changes the schema, and the widget only reads the store ([ADR 0012](../decisions/0012-share-the-store-through-an-app-group.md)).

## Overview

| Step | Outcome | Size |
| --- | --- | --- |
| [0. Decide](#step-0-decide) | The open questions are answered | Small |
| [1. Derive the values](#step-1-derive-the-values) | One tested type holds everything the widget shows | Small |
| [2. Open a coffee from a link](#step-2-open-a-coffee-from-a-link) | A link opens the page of a certain coffee | Medium |
| [3. Share code between the widgets](#step-3-share-code-between-the-widgets) | The second widget can reuse what the first one has | Small |
| [4. Build the widget](#step-4-build-the-widget) | Coffee Shelf can be added to the Home Screen | Medium |
| [5. Update the docs](#step-5-update-the-docs) | The docs describe what was built | Small |
| [6. Check on the device](#step-6-check-on-the-device) | The widget works with the real data | Small |

## Step 0: Decide

- [x] **In which order are the coffees shown?**
  - **Decision:** the oldest roast first, because the widget should show what to use up first. Coffees without a roast date come last.
  - The alternative was the order of the shelf in the app, which starts with the coffee that was refilled longest ago. Both are often the same. They differ if older beans were bought later.
- [x] **What happens if a coffee is being edited when a row is tapped?**
  - The edit screen is a page, not a sheet, so the rule from [ADR 0013](../decisions/0013-open-screens-from-widgets-with-links.md) doesn't cover it. Opening another coffee would discard what was typed.
  - **Decision:** treat it like an open sheet. The link does nothing, and the edit screen stays. ADR 0013 has a note about it.
- [x] **How does a link name a coffee?**
  - **Decision:** with its roaster and then its name. The use cases already make sure that no two coffees have the same combination. If a coffee is renamed, the save reloads the widget and its links.
  - **The identifier of SwiftData** would be the obvious choice, but Apple notes that a decoded `PersistentIdentifier` doesn't equal one from the store. In a short test on macOS it did, even after opening the store again. Relying on that would still contradict the documentation.
  - **A new ID in the model** would be the cleanest, but needs a new schema version and a migration of the real data.
- [x] **What if there are more coffees than rows?**
  - **Decision:** show the first ones in the chosen order and "+2 more" below. Usually there are one to three coffees, so this is rare.
- [x] **Which layout and sizes?** Decided with the prototypes in step 4.
  - **Decision:** rows like the shelf in the app, in small and medium. They come closest to the experience in the app and reuse its visual language.
  - **Small** shows only the coffee to use up first. **Medium** shows up to three, or two and "+2 more".
  - **Large** was left out, because it is mostly empty with the usual one to three coffees.
  - The alternatives were labels that fill like a container, and rows that start with a large number.

**Outcome:** the questions have an answer.

## Step 1: Derive the values

- [x] Add `CoffeeShelf` to `Models/Projections/` in `CoffeeCore`. Like `NextBrew`, it holds plain values and is read from a `ModelContext`. It has one item for each coffee that isn't empty:

  | Value | Source |
  | --- | --- |
  | Roaster, name and roast category | The coffee. Roaster and name are also needed for the link |
  | Brews left | `SupplyForecast`. Missing if the coffee was never brewed |
  | Grams left | `amountLeft` |
  | Share left | `SupplyLevel`, for the bag and for the warning when beans run low |
  | Roast date | The newest refill. Missing if there is none |

- [x] Keep the roast date instead of the freshness. The freshness depends on the day, and the widget prepares several days at once in step 4.
- [x] Sort as decided in step 0, and give coffees with the same date a fixed order: by roaster and then name.
- [x] Add tests, and prove for each that it can fail:
  - empty coffees are left out
  - the order is the one from step 0, also without a roast date and with equal dates
  - brews left and the share left equal those of the shelf in the app
  - a coffee that was never brewed has grams, but no brews left
  - the roast date is the one of the newest refill

**Verify:** `swift test` in `coffee-journey/CoffeeCore` passes.

**Outcome:** everything the widget shows comes from one tested type and can't differ from the shelf in the app. Nothing changes on screen yet.

## Step 2: Open a coffee from a link

- [x] Add a case for a coffee to `AppLink`, as decided in step 0. Names can contain spaces, umlauts, `&` or `/`, so build and read the URL with `URLComponents`.
- [x] Give `ContentView` a selected tab. So far no code can switch tabs, and the link has to open the Coffee tab from everywhere.
- [x] Open the page through the router of the Coffee tab ([ADR 0006](../decisions/0006-present-screens-through-coordinators-and-routers.md)): select the coffee and remove the pages on top of it.
- [x] `SheetCoordinator.open(_:in:)` only knows sheets. Move the handling of links to a place that can reach the sheets, the tab and the router, and keep the one rule for open sheets there.
- [x] Do nothing except open the app if a sheet is open, a coffee is being edited, an alert is open, or the coffee no longer exists.
  - **Result:** the alert was added after a check in the simulator. The alert to delete a recipe stayed open above the page of another coffee.
- [x] Add tests, and prove for each that it can fail:
  - a link survives being written and read, also with special characters in the name
  - the right coffee opens if two coffees share the name or the roaster
  - the Coffee tab is selected, and pages on top of the coffee are gone
  - an open sheet and an open edit screen stay as they are
  - a link to a deleted coffee changes nothing
  - the link to the next brew still works

**Verify:** all tests pass. Open the link in a simulator, in a copy of the app with a registered URL scheme:

1. With the app closed, in the background, and on each tab.
2. From the page of another coffee, and from a page on top of it, such as the brew history.
3. With unsaved changes in the edit screen.
4. With an open delete alert. The alert must not delete anything or stay behind on the wrong coffee.

**Outcome:** the app can be told from outside to open a certain coffee. Machine Care can use the same way for equipment.

## Step 3: Share code between the widgets

- [x] Move what both widgets need out of `NextBrewWidget.swift`: reading the store with its log message, trying again after 15 minutes, the short message, the corner light and the color of the labels.
- [x] Don't build a common timeline provider. Next Brew has one entry, and Coffee Shelf has one for each day.
- [x] Share `CoffeeBagIndicator` and `RoastCategory+Color` with the widget target, like `CJSymbol` and the colors.
- [x] Move the symbols and colors of the freshness out of `CoffeeShelfEntryView`, so that the app and the widget use the same ones.

**Verify:** the previews of Next Brew and of the shelf in the app look the same as before.

**Outcome:** nothing changes on screen, and the next step only adds what is new.

## Step 4: Build the widget

- [x] Build a prototype of the layout with sample data, in small, medium and large. Look at them with one, two, three and five coffees and decide together which sizes to offer, before finishing the widget.
  - Each row needs the name, the brews left and the freshness. Grams only fit if there is room.
  - Rows must be easy to hit, at least 44 points high. That leaves about two to three rows in medium.
  - Small could show only the first coffee, or up to two with less detail.
- [x] Add `CoffeeShelfWidget` with the kind `coffee-shelf`, in the chosen sizes.
- [x] Prepare the timeline for the next 7 days, with a new entry at each midnight, because the freshness changes with the day. WidgetKit then asks for new entries. A save in the app still reloads the widget right away.
- [x] Calculate the age of the beans from the date of the entry. The relative date format of the app counts from the current time, but WidgetKit draws the entries in advance.
- [x] Link each row to its coffee. A tap next to the rows only opens the app.
- [x] Show the content for each state:

  | State | Content |
  | --- | --- |
  | Normal | The coffees in the order from step 0 |
  | More coffees than rows | The first ones, and how many are missing |
  | Coffee that was never brewed | Grams instead of brews left |
  | Coffee without a roast date | No freshness |
  | No beans left | A hint to refill or add a coffee |
  | Store can't be read | The request to open the app |

- [x] Show the stored data in the widget gallery, or a sample if the shelf is empty.
- [x] Don't rely on color alone for freshness and low supply. Tinted widgets lose their colors, so the symbols have to be enough.
- [x] Give each row one label for VoiceOver.
- [x] Add previews for every state and a long coffee name. Render each one and look at it, also in dark mode, tinted and with large text.

**Verify:** in a simulator with sample data, in this order:

1. The widget shows the same coffees and values as the shelf in the app.
2. Each row opens its coffee, once with the app closed and once with it in the background.
3. After a brew, the widget shows the new number of brews left.
4. After emptying a coffee, it disappears from the widget. After a refill, it is back with the new roast date.
5. After renaming a coffee, its row still opens it.
6. After midnight, the age of the beans has changed without opening the app.

**Judgement:** whether a glance is enough to tell which beans to use next.

**Outcome:** the Home Screen shows what is in the containers, and a tap leads to the coffee.

## Step 5: Update the docs

- [ ] `architecture.md`: describe how a link opens a page, what the widgets share, and how to plan a timeline for values that change with time.
- [ ] `widgets.md`: note that Coffee Shelf is built, and correct what was decided differently.

**Outcome:** a reader finds out how to add the next widget without reading the code of the first two.

## Step 6: Check on the device

- [ ] Run all tests in debug and release, and the release build, with the commands from the [architecture page](../architecture.md#tests-previews-and-sample-data).
- [ ] Install the app on the iPhone over the current one, and repeat the checks of step 4 with the real data.
- [ ] Look at the widget once in StandBy, including night mode.
- [ ] Keep it on the Home Screen for a few days, so that the age of the beans changes at least once by itself.

**Outcome:** Coffee Shelf is ready to merge.
