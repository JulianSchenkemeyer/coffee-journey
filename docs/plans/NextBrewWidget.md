# Next Brew Widget

Build the Home Screen widget described in [Next Brew](../widgets.md#next-brew): set up the next shot without opening the app.

The steps are ordered so that the app builds and works after each one. Make each step its own commit.

**Not in this plan:**

- **Starting a Brew Session with Start:** until the session exists, Start only opens the brew form.
- **The start button for the Lock Screen and Control Center:** it starts nothing but a Brew Session, so it has to come after it.

No step changes the schema, and the widget still only reads the store ([ADR 0012](../decisions/0012-share-the-store-through-an-app-group.md)).

## Overview

| Step | Outcome | Size |
| --- | --- | --- |
| [0. Decide](#step-0-decide) | The open questions are answered and the ADR is written | Small |
| [1. Derive the values](#step-1-derive-the-values) | One tested type holds everything the widget shows | Small |
| [2. Open the brew form from a link](#step-2-open-the-brew-form-from-a-link) | A link opens the brew form for the right coffee | Medium |
| [3. Build the widget](#step-3-build-the-widget) | Next Brew replaces the sample widget | Medium |
| [4. Update the docs](#step-4-update-the-docs) | The docs describe what was built | Small |
| [5. Check on the device](#step-5-check-on-the-device) | The widget works with the real data | Small |

## Step 0: Decide

- [x] **How does a widget open a screen?**
  - **Decision:** links open screens, and App Intents are added only where a feature needs them. See [the ADR](../decisions/NNNN-open-screens-from-widgets-with-links.md).
  - Links (`Link` and `widgetURL` in the widget, `onOpenURL` in the app) are what Apple documents for opening a screen from a widget or a Live Activity.
  - App Intents are required for the Lock Screen button, for starting a Live Activity without opening the app, and for choosing the equipment in Machine Care. Next Brew needs none of this.
  - Opening a screen with an intent is possible too. To deliver one to a SwiftUI view at launch, Apple requires the app to declare support for multiple scenes, even if it has only one.
- [x] **What if a sheet is already open when Start is tapped?**
  - **Decision:** it stays open and nothing else happens, so nothing typed is lost. An alert that asks whether to discard it was the other option. Add it if Start turns out to be confusing in step 5.
- [x] **What does a tap next to Start do?**
  - **Decision:** it only opens the app.
- [x] **Which sizes?**
  - **Decision:** left open until the prototype in step 3.
- [x] Write the ADR for opening screens from outside the app, as `NNNN-…` with the status `Proposed`. Include the reasons for the choice, and the rule for open sheets.

**Outcome:** the questions have an answer, except for the sizes, and the ADR is ready to be accepted.

## Step 1: Derive the values

- [x] Add `NextBrew` to `Models/Projections/` in `CoffeeCore`. Like `CurrentCoffee`, it holds plain values and is read from a `ModelContext`:

  | Value | Source |
  | --- | --- |
  | Coffee name | The coffee brewed last that still has beans, as in `CurrentCoffee` |
  | Grind setting with its number of decimals, temperature, dose | The suggested values of `coffee.lastUsedRecipe`, with which the brew form starts too. Missing if the coffee has no recipe |

- [x] Put the search for the coffee in one function that returns the `Coffee`. Step 2 needs the model, and both must find the same one.
- [x] Add tests, and prove for each that it can fail:
  - the coffee brewed last is used, and one that is used up is skipped
  - there is no next brew without a brew
  - the parameters equal those of a new `BrewDraft` for the coffee
  - a coffee without a recipe has no parameters
  - a stepless grinder keeps its decimal

**Verify:** `swift test` in `coffee-journey/CoffeeCore` passes.

**Outcome:** everything the widget shows comes from one tested type and can't differ from what the brew form suggests. Nothing changes on screen yet.

## Step 2: Open the brew form from a link

- [x] Add a type for the links, with one case for the next brew. It creates the URL and reads it back. The app and the widget target both need it, so it is in `CoffeeCore`, which both already use.
- [x] Don't put the ID of the coffee in the link. The app looks the coffee up with the function from step 1. Apple notes that a decoded `PersistentIdentifier` doesn't equal one from the store, so Bean Shelf will have to solve this, but Next Brew doesn't.
- [x] Handle the link where the store is open, and present `.brew(coffee, nil)` through the `SheetCoordinator` ([ADR 0006](../decisions/0006-present-screens-through-coordinators-and-routers.md)). The sheet belongs to the whole app, so no tab has to be switched.
- [x] Follow the rule for open sheets from step 0. This matters most for an open brew form: it would keep its draft but get the new coffee, and could save the brew with a recipe of another coffee.
- [x] Do nothing except open the app if the link is unknown or there is no coffee to brew.
- [x] Add tests for the link and its handling: it survives being written and read, an unknown link is ignored, the right coffee is presented, and an open sheet stays.

**Verify:** all tests pass. The link was also opened in a simulator, in a copy of the app with a registered URL scheme: with the app closed, in the background, and with a changed brew form open. Step 3 repeats this with the widget.

**Outcome:** the app can be told from outside to open the brew form, without losing data that is being entered. Later widgets only add a case.

## Step 3: Build the widget

- [x] Build a prototype of the layout with sample data, in small and medium. Look at both as previews and decide together which sizes to offer, before finishing the widget.
  - **Decision:** no last shot. It was part of the first prototype and didn't seem helpful. Only the coffee, its parameters and Start remain.
  - **Decision:** small and medium. All three values are equally large, and Start is a round button in line with them. In small it takes the place of a fourth value.
- [x] Add `NextBrewWidget` with the kind `next-brew`, in the chosen sizes. Take over the timeline provider of the sample: it opens the store each time. Nothing in the widget changes by itself, so it needs no planned updates, only the reload after each save. If the store can't be read, it tries again after 15 minutes.
- [x] Show the content for each state:

  | State | Content |
  | --- | --- |
  | Normal | Coffee, grind setting, temperature, dose and Start |
  | Coffee without a recipe | Coffee and Start, with a short note instead of the parameters |
  | Nothing to brew | A hint to brew a coffee first |
  | Store can't be read | The request to open the app |

- [x] Check whether the URL scheme has to be registered for the link of the widget to work. Registering it lets other apps open the link too, so leave it out if it isn't needed.
  - **Result:** it isn't needed. Start also works in the small widget, and a tap next to it only opens the app.
- [x] Make the grind setting, temperature and dose the most prominent part. They are what is needed at the machine.
- [x] Share `CJSymbol` and the colors with the widget target instead of copying them. Both are only in the app target today.
- [x] Keep Start readable in tinted widgets, which lose its color. Give the parameters and Start a label for VoiceOver.
- [x] Add previews for every state, a long coffee name and a grind setting with a decimal. Render each one and look at it, also in dark mode, tinted and with large text.
- [x] Remove `CurrentCoffeeWidget`, `CurrentCoffee` and `CurrentCoffeeTests`. `WidgetReloader` and `openForReading()` stay.

**Verify:** in a simulator with sample data, in this order:

1. The widget gallery offers Next Brew and no longer offers Current Coffee.
2. The widget shows the same parameters as the brew form of that coffee.
3. Start opens the brew form for that coffee, once with the app closed and once with it in the background.
4. Start with an open form leaves that form as it is.
5. After saving a brew that changes the recipe, the widget shows the new parameters.
6. After emptying the coffee, the widget moves on to the next one.

**Judgement:** whether the parameters can be read at a glance from the distance of a coffee machine.

**Outcome:** the next shot can be prepared from the Home Screen, and Start leads to the filled-in brew form. The sample widget is gone.

## Step 4: Update the docs

- [x] `architecture.md`: replace `CurrentCoffee` as the example for timeline values, and describe how a link opens a screen and how to add one.
- [x] `widgets.md`: correct the sentence that nothing is built yet, and note that Start doesn't begin a Brew Session so far.
- [x] Search `docs/` for `CurrentCoffee` and `Current Coffee`. Only this plan may still name them.
- [ ] Just before merging, give the ADR its number and add it to the table in `docs/decisions/README.md`.

**Outcome:** a reader finds out how to add the next widget without reading the code of this one.

## Step 5: Check on the device

- [ ] Run all tests in debug and release, and the release build, with the commands from the [architecture page](../architecture.md#tests-previews-and-sample-data).
- [ ] Install the app on the iPhone over the current one. The coffees and brews are still there.
- [ ] Repeat the checks of step 3 with the real data.
- [ ] Use the widget for a few real brews before starting with Brew Session.

**Judgement:** whether the widget replaces opening the app to look up the parameters. If not, change it before the next widget copies its structure.

**Outcome:** Next Brew is ready to merge, and its structure is a proven starting point for the other widgets.
