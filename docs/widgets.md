# Widgets, controls and Live Activities

What Coffee Journey should offer outside the app, and why. This is a concept from an interview about one user's routine in January 2027. So far all Home Screen widgets are built: Next Brew, Coffee Shelf, Machine Care and Coffee Facts. This page doesn't cover the implementation.

## The routine behind it

1. **Choose:** there is usually one coffee on the shelf, at most two or three. The next brew is mostly a repeat of the last one. Exceptions are a decaf or beans for milk drinks.
2. **Prepare:** the grind setting, temperature and dose are needed up front. Output and extraction time only matter later.
3. **Brew and taste:** the phone is locked to focus on the drink.
4. **Log:** sometimes during the brew, often all at once afterwards. Brews that are logged afterwards are the most likely to be forgotten. Hours later the parameters can roughly be recalled, but the taste can't.

## Overview

| Priority | Item | Question it answers | Where |
| --- | --- | --- | --- |
| 1 | [Next Brew](#next-brew) | How do I set up my next shot? | Home Screen widget, and a start button for the Lock Screen and Control Center |
| 2 | [Brew Session](#brew-session) | How did it taste, before I forget? | Live Activity |
| 3 | [Coffee Shelf](#coffee-shelf) | What is in my containers? | Home Screen widget |
| 4 | [Machine Care](#machine-care) | When did I last clean this? | Home Screen widget |
| 5 | [Coffee Facts](#coffee-facts) | What has my coffee life been like? | Home Screen widget |

## Next Brew

**Purpose:** prepare the next shot without opening the app.

**Home Screen widget**

- Shows the coffee, grind setting, temperature and dose.
- Uses the coffee that was brewed last.
- Start opens the brew form and starts a Brew Session. Until Brew Session is built, it only opens the form.

**Start button for the Lock Screen and Control Center**

- Starts the brew for the last coffee without showing parameters first. The same control can be used with the Action button.
- Starts only the Brew Session. The phone stays locked, and the parameters appear in the Live Activity.

## Brew Session

**Purpose:** capture the taste while it is fresh, and don't lose the brew. Timing the shot is not the goal.

- **Starts** with the brew button in the app, or with Start in Next Brew.
- **While brewing:** shows the target values of the recipe.
- **While tasting:** invites to taste, for example "Focus: how does the espresso taste?". The reminder comes 2 minutes after reaching the rating page of the form.
- **Tap:** opens the brew form where it was left, to finish logging.
- **Ends** when the brew is saved or cancelled. Closing the form counts as cancelling. A session started without the form needs its own way to cancel.

If the rating page is never reached, there is no reminder. The Live Activity on the Lock Screen has to be enough for now.

## Coffee Shelf

**Purpose:** know what is there, how much is left and what to use up first. Beans are kept in containers without a label, so the widget acts as the label.

- Shows the name, brews left and age of each coffee, with a symbol for the freshness. A coffee that was never brewed shows its grams instead of the brews left. Medium shows both if there is a single coffee. Brews left matter more than grams.
- Starts with the oldest roast, because it should be used up first.
- Small shows only this coffee. Medium shows up to three, or two and how many are missing.
- Shows only coffees that are not empty.
- Helps with choosing something different, noticing in time that beans run low, and using up beans before they are too old.
- Tap opens the page of the coffee. Rows must be large enough to hit, so few large rows are better than many small ones.

## Machine Care

**Purpose:** see the last maintenance without searching for it in the app. This is most useful for the grinder, because its dirt can't be seen.

- Shows one large number with what it counts, and the date of the last maintenance. A setting switches the number between the uses since the last maintenance and the total uses.
- Kettles and milk frothers have no counted uses, so they show the days since the last maintenance.
- Shows one piece of equipment, chosen by editing the widget. Until then it is the grinder used most, which can change by itself if another one is used more. Several widgets can sit next to each other, so there is only a small size.
- Asks to choose again if the equipment was deleted or renamed.
- Needs no comparison or rating of the number, and is useful before fixed maintenance intervals exist.
- Tap opens the page of the equipment.

## Coffee Facts

**Purpose:** fun and curiosity. It doesn't lead to an action, which is why it has the lowest priority.

- Shows one random fact a day: the brews, the top coffee or the usual time of the last month, the different coffees, the beans used, the top roaster or the busiest day of the last 12 months, or all brews so far.
- Every fact has the same chance, so the same one can come up several days in a row.
- Leaves out facts with too little data to be interesting, such as a top coffee with two brews.
- Uses the time spans of the Stats tab instead of calendar months and years. The numbers are the same in both places, and there is something to tell on the first days of a year.
- A setting switches between a sentence, such as "You brewed 52 coffees in the last month", and a large value. It comes in small and medium.
- Tap opens the Stats tab.

## Later

- Notifications for unfinished brews, as an alternative to the Live Activity
- A warm-up phase in the Brew Session
- A Live Activity for maintenance, with its steps and soaking times
- Progress towards a fixed maintenance interval in Machine Care, such as "20 of 50 uses"

## Considered and dropped

- **Peak Countdown and Fuel Gauge:** Coffee Shelf covers freshness and supply.
- **Dialing-In Coach:** the last shot in Next Brew was meant to cover it, before that was dropped too.
- **The last shot in Next Brew**, with its thumb and taste: it didn't seem helpful once it was seen in a prototype.
- **Coffee Year**, a grid of brew days: replaced by Coffee Facts.
- **Same Again**, logging a copy of the last brew: not selected.
- **A shot timer:** Brew Session is about the taste instead.
