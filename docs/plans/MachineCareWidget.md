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
| [1. Derive the values](#step-1-derive-the-values) | One tested type holds everything the widget shows | Small |
| [2. Open equipment from a link](#step-2-open-equipment-from-a-link) | A link opens the page of a certain piece of equipment | Small |
| [3. Choose the equipment](#step-3-choose-the-equipment) | A simple widget lets you choose the equipment | Medium |
| [4. Finish the widget](#step-4-finish-the-widget) | Machine Care looks right in every state | Medium |
| [5. Update the docs](#step-5-update-the-docs) | The docs describe what was built | Small |
| [6. Check on the device](#step-6-check-on-the-device) | The widget works with the real data | Small |

## Step 0: Decide

- [x] **How does the widget remember the chosen equipment?** iOS stores the choice with the widget, so it needs something to find the equipment again.
  - **Decision:** the name of the equipment, for now. The next schema migration adds a real identifier, see the [schema tasks](../tasks/schema-changes.md#identify-equipment-in-widgets-and-links).
  - **Until then**, a widget loses its equipment when that is renamed. If two pieces of equipment have the same name, which no rule forbids, the widget shows the first one in the list.
  - **The identifier of SwiftData**, written as text, was the alternative. It stayed the same in a test on macOS, but Apple doesn't promise that.
- [x] **What does a new widget show before something was chosen?**
  - **Decision:** the grinder used most, because its dirt can't be seen. Without a grinder, the machine used most, and otherwise the first equipment in the list.
- [x] **What happens when the chosen equipment can't be found, because it was deleted or renamed?**
  - **Decision:** the widget is empty and asks to configure it. Switching to other equipment by itself could go unnoticed.
- [x] **What is shown for equipment whose uses aren't counted?** Only machines and grinders are part of a brew.
  - **Decision:** all kinds of equipment can be chosen. Without a count, the widget shows only the days since the last maintenance.
- [x] **Where does a tap lead?**
  - **Decision:** to the page of the equipment.
- [x] **Which sizes and layout?** Decided with the prototypes in step 4.
  - **Decision:** only small, laid out like the equipment page: the name, one large number with what it counts below, and the date of the last maintenance.
  - **The other prototypes** were like the small Coffee Shelf, which was the fullest, and like Next Brew, which left gaps for equipment without a count.
- [x] **Which number is shown?**
  - **Decision:** a setting of the widget, "Show", switches between the uses since the last maintenance and the total uses. New widgets show the uses since the last maintenance. Equipment without a count shows the days with either choice.

**Outcome:** the questions have an answer.

## Step 1: Derive the values

- [x] Add a projection to `Models/Projections/` in `CoffeeCore`, with plain values like `NextBrew` and `CoffeeShelf`:

  | Value | Source |
  | --- | --- |
  | Name, brand and type | The equipment. The name is also needed for the link |
  | Uses since the last maintenance | `usesSinceLastMaintenance`. Missing if uses aren't counted |
  | Last maintenance | `lastMaintenance`. Missing if there was none |
  | Total uses | `totalUses`. Missing if uses aren't counted |

- [x] Keep the date of the last maintenance, and calculate the days since then for a given date, because they change every day.
- [x] Don't use `EquipmentStatistics`. It goes through all brews, and the widget needs none of its other numbers.
- [x] Hold all equipment in the order of the list to choose from: by type, name and then brand. Find one by its name, and the one for a new widget as decided in step 0.
- [x] Add tests, and prove for each that it can fail:
  - the values equal those on the page of the equipment
  - equipment without counted uses has no uses, only the date
  - equipment that was never maintained has no date
  - the days change at midnight, not after 24 hours
  - equipment is found by its name, and a name that is gone finds nothing
  - the equipment for a new widget is the one from step 0, also without a grinder and without any equipment

**Verify:** `swift test` in `coffee-journey/CoffeeCore` passes.

**Outcome:** everything the widget shows comes from one tested type and can't differ from the app.

## Step 2: Open equipment from a link

- [x] Add a case for equipment to `AppLink`, with the name of the equipment.
- [x] Open the page in `AppLinkOpener`: select the equipment, remove the pages on top of it and switch to the Equipment tab.
- [x] Keep the rules of ADR 0013: do nothing while a sheet or an alert is open. Equipment is edited in a sheet, so this needs no new rule. The link also does nothing while a coffee is being edited in the other tab, because the ADR says so for every link to a page.
- [x] Add tests, and prove for each that it can fail:
  - the link survives being written and read
  - the Equipment tab is selected, and the maintenance history on top of the page is gone
  - an open sheet or alert stays as it is
  - a link to deleted or renamed equipment changes nothing

**Verify:** all tests pass. Open the link in a simulator, in a copy of the app with a registered URL scheme, with the app closed, in the background and with an open delete alert.

**Outcome:** the app can be told from outside to open a certain piece of equipment.

## Step 3: Choose the equipment

Build this with a plain layout first. It is the part with the most unknowns, because it can only be tested by hand.

- [x] Add the configuration: an intent with one optional parameter for the equipment, and the query that offers the list. Both read through `WidgetStore.read` and only translate the values from `CoffeeCore`, because tests can't reach the widget target.
- [x] Show name and type in the list, and the brand too. Equipment with the same name is offered only once, because the widget finds it by name.
- [x] Add `MachineCareWidget` with the kind `machine-care`. Like the kind, the names of the intent and its parameter must not change later, because widgets on the Home Screen store them.
- [x] Use the equipment from step 0 while nothing is chosen, and ask to configure the widget if the chosen one is gone.
- [x] Make sure that the intent isn't offered in Shortcuts or Siri. It only configures the widget.

**Verify:** in a simulator with sample data:

1. A new widget shows the equipment from step 0 without any setup.
2. Editing the widget offers all equipment. The choice is shown right away and is still there after a restart.
3. Two widgets show different equipment.
4. After deleting or renaming the chosen equipment, the widget asks to configure it. Choosing again works.

**Outcome:** the unknown part of the first configurable widget works.

## Step 4: Finish the widget

- [x] Build a prototype of the layout with sample data: a grinder, a machine with four-digit total uses, a kettle and equipment that was never maintained. Look at one alone and at two next to each other, and decide together before finishing the widget.
  - The number since the last maintenance is the main value. It must be clear what it counts.
  - Use the name, number and label styles from `WidgetStyle.swift`, and the symbols of the equipment types from the app.
- [x] Add the setting "Show" to the configuration, and decide in `CoffeeCore` which number a piece of equipment shows.
- [x] Show the last maintenance as a date such as "10 Dec", and add the year once it is a year ago or more.
- [x] Prepare the timeline for the next 7 days with an entry at each midnight. Calculate the days from the date of the entry, as in Coffee Shelf.
- [x] Link the widget to the page of its equipment.
- [x] Show the content for each state:

  | State | Content |
  | --- | --- |
  | Machine or grinder | Uses since the last maintenance or total uses, and the date of the last maintenance |
  | Kettle or milk frother | Days since the last maintenance and its date |
  | Never maintained | "Never maintained", with the uses so far or total uses if they are counted |
  | No equipment in the app | A hint to add some |
  | Chosen equipment deleted or renamed | The request to configure the widget, and how: touch and hold it |
  | Store can't be read | The request to open the app |

- [x] Show the stored data in the widget gallery, or a sample if there is no equipment.
- [x] Give the widget one label for VoiceOver that says everything it shows.
- [x] Add previews for every state and a long name. Render each one and look at it, also in dark mode, tinted and with large text.

**Verify:** in a simulator with sample data:

1. The widget shows the same values as the page of the equipment.
2. A tap opens this page, once with the app closed and once with it in the background.
3. After a brew, its machine and grinder count one more. After deleting the brew, the use is gone again.
4. After a maintenance, the count starts at 0 with the new date.

**Judgement:** whether a glance is enough to tell when the grinder was last cleaned, and what the large number means.

**Outcome:** the Home Screen shows the last maintenance, and a tap leads to the equipment.

## Step 5: Update the docs

- [x] `architecture.md`: describe how a widget is configured, that equipment is found by its name for now, and what must not be renamed.
- [x] `widgets.md`: note that Machine Care is built, and correct what was decided differently.

**Outcome:** a reader finds out how to build another configurable widget.

## Step 6: Check on the device

- [x] Run all tests in debug and release, and the release build, with the commands from the [architecture page](../architecture.md#tests-previews-and-sample-data). The release build matters here, because intents are found through data that is created while building.
- [ ] Install the app on the iPhone over the current one, add two widgets and choose different equipment.
- [ ] Repeat the checks of step 4 with the real data, and look at the widget once in StandBy.
- [ ] Install the app once more over itself. Both widgets must keep their equipment.

**Outcome:** Machine Care is ready to merge.
