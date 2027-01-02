# Coffee Facts Widget

Build the Home Screen widget described in [Coffee Facts](../widgets.md#coffee-facts): show one random fact about your coffee life every day, just for fun.

The steps are ordered so that the app builds and works after each one. Use atomic commits: each one contains a single change that makes sense by itself, so a step can have several.

**Not in this plan:**

- **Choosing a fact:** the only setting is the style. The surprise is the point.
- **New statistics:** every fact comes from numbers that the Stats tab already calculates.
- **Advice or goals:** the facts don't rate how much or how well you brew.

No step changes the schema, and the widget only reads the store ([ADR 0012](../decisions/0012-share-the-store-through-an-app-group.md)). Its link follows [ADR 0013](../decisions/0013-open-screens-from-widgets-with-links.md), so no new ADR is needed.

## Overview

| Step | Outcome | Size |
| --- | --- | --- |
| [0. Decide](#step-0-decide) | The open questions are answered | Small |
| [1. Derive the facts](#step-1-derive-the-facts) | One tested type knows all facts and which one belongs to a day | Medium |
| [2. Open the stats from a link](#step-2-open-the-stats-from-a-link) | A link opens the Stats tab | Small |
| [3. Build the widget](#step-3-build-the-widget) | Coffee Facts can be added to the Home Screen | Medium |
| [4. Update the docs](#step-4-update-the-docs) | The docs describe what was built | Small |
| [5. Check on the device](#step-5-check-on-the-device) | The widget works with the real data | Small |

## Step 0: Decide

- [x] **Which time spans do the facts cover?** The concept says "this month" and "this year". The Stats tab counts differently: its month is the last 30 days, extended to a whole week, and its year is the current month and the 11 before it.
  - **Decision:** the time spans of the Stats tab, worded as "last month" and "last 12 months". The widget then shows the same numbers as the tab. It also has something to tell on the first days of a month or year.
  - The alternative was the calendar month and year. The words are simpler, but the numbers differ from the Stats tab, and early in January most facts are about a handful of brews.
- [x] **Which facts are part of it?**
  - **Decision:** these eight. All but the number of different coffees are shown in the Stats tab as well, and that one is the length of its list "Beans per Coffee".

  | Fact | Example | Time span |
  | --- | --- | --- |
  | Brews | 52 brews | Month |
  | Most brewed coffee | Apas, 31 brews | Month |
  | Time of day with the most brews | Around 9:00 | Month |
  | Different coffees | 14 coffees | Year |
  | Beans used | 9.4 kg of beans | Year |
  | Most brewed roaster | Kaffeemacher, 120 brews | Year |
  | Busiest day | Saturday, 14 March, 6 brews | Year |
  | All brews | 612 brews | All |

  - Average dose, ratio and extraction time are left out, because they are about dialing in. The share of thumbs up is left out, because it rates the brews.
- [x] **How is the fact of the day chosen?**
  - **Decision:** at random, because it is more surprising not to know what comes next. Every fact that has enough data has the same chance. The same fact can come up several days in a row.
  - Widgets can't write to the store, so the choice isn't remembered. Instead, the day is the seed of the random choice. The fact then stays the same all day, also after a brew reloads the widget.
  - The alternative was a fixed order, in which a fact comes back after eight days.
- [x] **When is a fact left out?** The goal is to show only what is interesting.
  - **Decision:** if it has no value, or so little data that it says nothing. Another random fact takes its place. In numbers, which can be adjusted later:
    - A fact about brews needs at least 3 of them. For a favorite, the time of day and the busiest day, these are the brews of that coffee, roaster, hour or day.
    - The number of different coffees needs at least 2.
- [x] **Where does a tap lead?**
  - **Decision:** to the Stats tab, without changing the time span that is selected there.
- [x] **Which sizes and layout?** Decided with the prototypes in step 3.
  - **Decision:** two styles to choose from in the settings of the widget. **Sentence** tells the fact in words and highlights the value. It is the default, because it reads most like a fun fact. **Large value** shows the value with a title and the time span.
  - Both come in small and medium. Some facts have a long name in them, but one fact doesn't fill the large size.
  - The alternative was a coffee-colored card with a large symbol. It didn't match the other widgets.

**Outcome:** the questions have an answer.

## Step 1: Derive the facts

- [x] Add `CoffeeFact` to `Models/Projections/` in `CoffeeCore`. A fact has a kind, its values and its time span, without any text. Like the other projections for widgets, it holds plain values that outlive the store.
- [x] Take the values from `BrewStatistics`, so that they can't differ from the Stats tab. Load only the brews of the time span that a fact needs.
- [x] Calculate the facts for a given date. The time span moves with the day, so a fact prepared for next Tuesday can have another value than today.
- [x] Choose the fact of a day at random, with the day as the seed. Put all facts in a random order and take the first one with enough data, so that each of them has the same chance.
- [x] Add tests, and prove for each that it can fail:
  - each fact has the value of `BrewStatistics` for its time span
  - the same day always has the same fact, at any time of the day and after another brew
  - every fact has about the same chance, also if some are left out
  - a fact without enough data is skipped
  - there is no fact without brews
  - brews that leave the time span no longer count on a later day

**Verify:** `swift test` in `coffee-journey/CoffeeCore` passes.

**Outcome:** the facts come from one tested type. Nothing changes on screen yet.

## Step 2: Open the stats from a link

- [x] Add a case for the stats to `AppLink`.
- [x] Open the tab in `AppLinkOpener`, with the same rules as for a page: nothing happens while a sheet or an alert is open, or while a coffee is being edited.
- [x] Add tests, and prove for each that it can fail:
  - the link survives being written and read
  - the Stats tab opens, and the pages of the other tabs stay
  - an open sheet, an open alert and an open edit screen stay as they are

**Verify:** all tests pass. Open the link in a simulator, in a copy of the app with a registered URL scheme, with the app closed and in the background. The tab keeps the selected time span.

**Outcome:** the app can be told from outside to open the stats.

## Step 3: Build the widget

- [x] Build a prototype of the layout with sample data: a number, a long coffee name, a time and a date. Look at it in small and medium, and decide together before finishing the widget.
  - All facts need to fit one layout for each style, so that the widget doesn't look like a different one every day.
  - It should be fun to look at, and clear what the value means and which time it covers.
- [x] Add `CoffeeFactsWidget` with the kind `coffee-facts`, in the chosen sizes.
- [x] Prepare the timeline for the next 7 days with an entry at each midnight, as in Coffee Shelf. Each entry has the fact and the value of its day.
- [x] Add the configuration: an intent with one parameter for the style. Its names must not change later, because widgets on the Home Screen store them.
- [x] Link the widget to the stats.
- [x] Format numbers and weights like the Stats tab. Share `StatsFormat` and the format for hours with the widget target for this.
- [x] Show the content for each state:

  | State | Content |
  | --- | --- |
  | Normal | The fact of the day |
  | No brews, or too few for any fact | A hint to log some |
  | Store can't be read | The request to open the app |

- [x] Show a real fact in the widget gallery, or a sample if there is none.
- [x] Give the widget one label for VoiceOver that reads like a sentence.
- [x] Add previews for every fact, every state and a long name. Render each one and look at it, also in dark mode, tinted and with large text.
- [x] Measure the time and memory for reading all brews and preparing a week. A widget has much less memory than the app.

**Verify:** in a simulator with sample data:

1. The fact has the same value as the Stats tab with the same time span.
2. A tap opens the Stats tab, once with the app closed and once with it in the background.
3. After a brew, the widget shows the same fact with its new value.
4. After midnight, the fact of the new day is shown without opening the app. It can be the same one.

**Judgement:** whether the facts are fun, and whether any of them is boring or unclear.

**Outcome:** the Home Screen has a fact for every day.

## Step 4: Update the docs

- [x] `architecture.md`: add the widget to the description of the timelines.
- [x] `widgets.md`: note that Coffee Facts is built, and correct what was decided differently.

**Outcome:** the docs match the app.

## Step 5: Check on the device

- [x] Run all tests in debug and release, and the release build, with the commands from the [architecture page](../architecture.md#tests-previews-and-sample-data).
- [ ] Install the app on the iPhone over the current one, and repeat the checks of step 3 with the real data.
- [ ] Keep the widget on the Home Screen for a week, and see whether the facts stay interesting.

**Outcome:** Coffee Facts is ready to merge.
