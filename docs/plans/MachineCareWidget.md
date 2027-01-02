# Machine Care Widget

Build the Home Screen widget described in [Machine Care](../widgets.md#machine-care): see how much a piece of equipment was used since its last maintenance, without searching for it in the app.

The steps are ordered so that the app builds and works after each one. Use atomic commits: each one contains a single change that makes sense by itself, so a step can have several.

This is the first widget that can be configured. It needs App Intents, which [ADR 0013](../decisions/0013-open-screens-from-widgets-with-links.md) allows for features that depend on them.

**Not in this plan:**

- **Logging a maintenance from the widget:** it would have to write to the store, which [ADR 0012](../decisions/0012-share-the-store-through-an-app-group.md) rules out for now.
- **Rating the number:** no warning colors, no "overdue" and no comparison with the usual interval. That belongs to the fixed intervals and alerts planned for later.

No step changes the schema.

## Overview

| Step | Outcome | Size |
| --- | --- | --- |
| [0. Decide](#step-0-decide) | The open questions are answered | Small |
| [1. Identify equipment](#step-1-identify-equipment) | A piece of equipment can be found again from a stored text | Small |
| [2. Derive the values](#step-2-derive-the-values) | One tested type holds everything the widget shows | Small |
| [3. Open equipment from a link](#step-3-open-equipment-from-a-link) | A link opens the page of a certain piece of equipment | Small |
| [4. Choose the equipment](#step-4-choose-the-equipment) | A simple widget lets you choose the equipment | Medium |
| [5. Finish the widget](#step-5-finish-the-widget) | Machine Care looks right in every state | Medium |
| [6. Update the docs](#step-6-update-the-docs) | The docs describe what was built | Small |
| [7. Check on the device](#step-7-check-on-the-device) | The widget works with the real data | Small |

## Step 0: Decide

- [ ] **How does the widget remember the chosen equipment?**
  - iOS stores the choice with the widget. It has to survive renaming, and two pieces of equipment may have the same name and brand, because no rule forbids it. Name and brand, as used for coffees, are therefore not enough.
  - **Suggestion:** the identifier of SwiftData, written as text. To find the equipment again, compare this text with that of each piece of equipment. Apple notes that a *decoded* identifier doesn't equal one from the store, so it is never decoded. In a test on macOS, the text stayed the same after opening the store again, renaming, copying the store and migrating it.
  - **Risk:** Apple doesn't promise that the text keeps its form. If it changes, each widget asks to choose the equipment again. No data is lost.
  - **The alternative** is a new ID in the model. It is the cleanest, but needs a new schema version and a migration of the real data. It could be added with the other [schema changes](../tasks/schema-changes.md).
  - The choice is hard to reverse and affects links too, so write it down in a new ADR.
- [ ] **What does a new widget show before something was chosen?**
  - **Suggestion:** the grinder used most, because its dirt can't be seen. Without a grinder, the machine used most, and otherwise the first equipment by name.
  - The alternative is a request to choose. Every new widget would then need setup before it shows anything.
- [ ] **What happens when the chosen equipment is deleted?**
  - **Suggestion:** ask to choose again. Switching to other equipment by itself could go unnoticed, and the numbers would be read as those of the deleted one.
- [ ] **What is shown for equipment whose uses aren't counted?** Only machines and grinders are part of a brew.
  - **Suggestion:** offer kettles and milk frothers too, and show the days since the last maintenance, like their page in the app.
- [ ] **Where does a tap lead?**
  - **Suggestion:** the page of the equipment, as assumed in the concept. The button to log a maintenance is on it.
  - The alternative is to open the maintenance checklist directly, which is one tap less but skips the history.
- [ ] **Which sizes and layout?** Decide with the prototypes in step 5.
  - **Suggestion:** only small. The concept places several of them next to each other, and there are only three values.

**Outcome:** the questions have an answer, and the ADR is accepted.

## Step 1: Identify equipment

- [ ] Add the identifier as text to `Equipment` in `CoffeeCore`, and a function that finds the equipment for a text. Write its parts in a fixed order, so that the same equipment always has the same text.
- [ ] Add tests with a store on disk, and prove for each that it can fail:
  - the text is the same after opening the store again, after renaming the equipment and after a migration
  - two pieces of equipment with the same name and brand are told apart
  - the text of deleted equipment finds nothing, even after new equipment was added
  - any other text finds nothing and doesn't crash

**Verify:** the tests pass on macOS and iOS.

**Outcome:** a widget and a link can name a piece of equipment. Nothing changes on screen yet.

## Step 2: Derive the values

- [ ] Add a projection to `Models/Projections/` in `CoffeeCore`, with plain values like `NextBrew` and `CoffeeShelf`:

  | Value | Source |
  | --- | --- |
  | Identifier | Step 1. Also needed for the link |
  | Name and type | The equipment |
  | Uses since the last maintenance | `usesSinceLastMaintenance`. Missing if uses aren't counted |
  | Last maintenance | `lastMaintenance`. Missing if there was none |
  | Total uses | `totalUses`. Missing if uses aren't counted |

- [ ] Keep the date of the last maintenance instead of the days since then, because those change every day.
- [ ] Don't use `EquipmentStatistics`. It goes through all brews, and the widget needs none of its other numbers.
- [ ] Add the list of all equipment to choose from, sorted by type and then name, and the equipment for a new widget as decided in step 0.
- [ ] Add tests, and prove for each that it can fail:
  - the values equal those on the page of the equipment
  - equipment without counted uses has no uses, only the date
  - equipment that was never maintained has no date
  - the equipment for a new widget is the one from step 0, also without a grinder and without any equipment

**Verify:** `swift test` in `coffee-journey/CoffeeCore` passes.

**Outcome:** everything the widget shows comes from one tested type and can't differ from the app.

## Step 3: Open equipment from a link

- [ ] Add a case for equipment to `AppLink`, with the text from step 1.
- [ ] Open the page in `AppLinkOpener`: select the equipment, remove the pages on top of it and switch to the Equipment tab.
- [ ] Keep the rules of ADR 0013: do nothing while a sheet or an alert is open. Equipment is edited in a sheet, so this needs no new rule. Also leave a coffee alone that is being edited in the other tab.
- [ ] Add tests, and prove for each that it can fail:
  - the link survives being written and read
  - the right equipment opens if two have the same name
  - the Equipment tab is selected, and the maintenance history on top of the page is gone
  - an open sheet or alert stays as it is
  - a link to deleted equipment changes nothing

**Verify:** all tests pass. Open the link in a simulator, in a copy of the app with a registered URL scheme, with the app closed, in the background and with an open delete alert.

**Outcome:** the app can be told from outside to open a certain piece of equipment.

## Step 4: Choose the equipment

Build this with a plain layout first. It is the part with the most unknowns, because it can only be tested by hand.

- [ ] Add the configuration: an intent with one optional parameter for the equipment, and the query that offers the list. Both read through `WidgetStore.read` and only translate the values from `CoffeeCore`, because tests can't reach the widget target.
- [ ] Show name and type in the list, and the brand too, so that equal names can be told apart.
- [ ] Add `MachineCareWidget` with the kind `machine-care`. Like the kind, the names of the intent and its parameter must not change later, because widgets on the Home Screen store them.
- [ ] Use the equipment from step 0 while nothing is chosen, and ask to choose again if the chosen one is gone.
- [ ] Make sure that the intent isn't offered in Shortcuts or Siri. It only configures the widget.

**Verify:** in a simulator with sample data:

1. A new widget shows the equipment from step 0 without any setup.
2. Editing the widget offers all equipment. The choice is shown right away and is still there after a restart.
3. Two widgets show different equipment.
4. After renaming the chosen equipment, the widget and the edit screen show the new name.
5. After deleting it, the widget asks to choose again.

**Outcome:** the unknown part of the first configurable widget works.

## Step 5: Finish the widget

- [ ] Build a prototype of the layout with sample data: a grinder, a machine with four-digit total uses, a kettle and equipment that was never maintained. Look at one alone and at two next to each other, and decide together before finishing the widget.
  - The number since the last maintenance is the main value. It must be clear what it counts.
  - Use the name, number and label styles from `WidgetStyle.swift`, and the symbols of the equipment types from the app.
- [ ] Prepare the timeline for the next 7 days with an entry at each midnight, if the widget shows days or "3 weeks ago". Calculate them from the date of the entry, as in Coffee Shelf.
- [ ] Link the widget to the page of its equipment.
- [ ] Show the content for each state:

  | State | Content |
  | --- | --- |
  | Machine or grinder | Uses since the last maintenance, its date and the total uses |
  | Kettle or milk frother | Days since the last maintenance and its date |
  | Never maintained | "Never maintained", with the uses so far if they are counted |
  | No equipment in the app | A hint to add some |
  | Chosen equipment deleted | The request to choose again |
  | Store can't be read | The request to open the app |

- [ ] Show the stored data in the widget gallery, or a sample if there is no equipment.
- [ ] Give the widget one label for VoiceOver that says everything it shows.
- [ ] Add previews for every state and a long name. Render each one and look at it, also in dark mode, tinted and with large text.

**Verify:** in a simulator with sample data:

1. The widget shows the same values as the page of the equipment.
2. A tap opens this page, once with the app closed and once with it in the background.
3. After a brew, its machine and grinder count one more. After deleting the brew, the use is gone again.
4. After a maintenance, the count starts at 0 with the new date.

**Judgement:** whether a glance is enough to tell when the grinder was last cleaned, and what the large number means.

**Outcome:** the Home Screen shows the last maintenance, and a tap leads to the equipment.

## Step 6: Update the docs

- [ ] `architecture.md`: describe how a widget is configured, how equipment is identified, and what must not be renamed.
- [ ] `widgets.md`: note that Machine Care is built, and correct what was decided differently.
- [ ] Number the ADR just before merging and add it to the table.

**Outcome:** a reader finds out how to build another configurable widget.

## Step 7: Check on the device

- [ ] Run all tests in debug and release, and the release build, with the commands from the [architecture page](../architecture.md#tests-previews-and-sample-data). The release build matters here, because intents are found through data that is created while building.
- [ ] Install the app on the iPhone over the current one, add two widgets and choose different equipment.
- [ ] Repeat the checks of step 5 with the real data, and look at the widget once in StandBy.
- [ ] Install the app once more over itself. Both widgets must keep their equipment.

**Outcome:** Machine Care is ready to merge.
