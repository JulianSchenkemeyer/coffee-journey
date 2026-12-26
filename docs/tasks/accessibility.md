# Accessibility tasks

Open accessibility findings from the [code review](../code-review.md), checked against the code on 26 December 2026. Each finding links to its original text, which has the full reasoning and WCAG references.

Work through the groups in order. The first one affects logging a brew, which is what the app is used for most. Tick off a task once it is done.

## 1. Core tasks

M2 is not an accessibility finding, but it depends on the text size and is small, so it belongs to this group.

### X3: Type brew values instead of only stepping

**Medium · Effort M** · Review: [X3](../code-review.md#x3-brew-values-can-only-be-changed-in-small-steps)

**Where:** [`BrewParameterFormView.swift:42-64`](../../coffee-journey/coffee-journey/Views/Coffee/BrewParameterFormView.swift#L42-L64), [`RecipeFormContent.swift:34-58`](../../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L34-L58), [`RefillBeansModalView.swift:28`](../../coffee-journey/coffee-journey/Views/Coffee/RefillBeansModalView.swift#L28), [`CoffeeFormView.swift:44`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L44), [`EquipmentFormView.swift:63`](../../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L63)

**Problem:** Steppers are the only input. Changing the output from 36.0 to 40.0 g takes 40 steps, which is especially hard with Switch Control, Voice Control or VoiceOver.

- [ ] Add a number field next to each stepper, with a Done button on the keyboard.
- [ ] Limit typed values to the valid range of the stepper.

### X5: Say whether a checklist step is done

**Medium · Effort S** · Review: [X5](../code-review.md#x5-checklist-steps-do-not-report-whether-they-are-done)

**Where:** [`ChecklistRow.swift:18-38`](../../coffee-journey/coffee-journey/Views/Components/ChecklistRow.swift#L18-L38)

**Problem:** The row is a plain button. Only its symbol, colour and strikethrough show whether the step is done, so VoiceOver may not say it.

- [ ] Hide the symbol from VoiceOver.
- [ ] Add the `.isToggle` trait and the value "Done" or "Not done".

### X8: Respect Reduce Motion in all animations

**Medium · Effort S** · Review: [X8](../code-review.md#x8-several-animations-ignore-reduce-motion)

**Where:** [`BrewDrinkModalView.swift:114`](../../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L114), [`BrewDrinkModalView.swift:129`](../../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L129), [`AddCoffeeModalView.swift:75`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/AddCoffeeModalView.swift#L75), [`MaintenanceTemplateForm.swift:75`](../../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L75), [`MaintenanceTemplateForm.swift:133`](../../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L133), [`ConsumptionSection.swift:123`](../../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L123)

**Problem:** These places call `withAnimation` directly, so Reduce Motion has no effect. The rule in the [architecture page](../architecture.md#motion-and-haptics) and its helper only cover `.animation(_:value:)`.

- [ ] Add a second helper in [`ReduceMotionAnimation.swift`](../../coffee-journey/coffee-journey/Views/Components/ReduceMotionAnimation.swift) that calls `withAnimation(reduceMotion ? nil : .default)`.
- [ ] Use it in all six places.
- [ ] Mention it in the architecture page.

### X12: Adapt layouts to large text

**Medium · Effort M** · Review: [X12](../code-review.md#x12-layouts-do-not-adapt-to-large-text)

**Where:** [`BrewSummaryGrid.swift:13`](../../coffee-journey/coffee-journey/Views/Components/BrewSummaryGrid.swift#L13), [`HighlightsSection.swift:113-123`](../../coffee-journey/coffee-journey/Views/Stats/HighlightsSection.swift#L113-L123), [`ConsumptionSection.swift:138`](../../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L138), [`CoffeeShelfEntryView.swift:65-79`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L65-L79), [`EquipmentShelfEntryView.swift:16-39`](../../coffee-journey/coffee-journey/Views/Equipment/EquipmentShelfEntryView.swift#L16-L39), [`RhythmSection.swift:46`](../../coffee-journey/coffee-journey/Views/Stats/RhythmSection.swift#L46), [`QualitySection.swift:45`](../../coffee-journey/coffee-journey/Views/Stats/QualitySection.swift#L45), [`BeanAgeChartView.swift:75`](../../coffee-journey/coffee-journey/Views/Coffee/Charts/BeanAgeChartView.swift#L75)

**Problem:** Columns stay side by side, some texts are limited to one line and several charts have a fixed height. At the largest size, the brew summary breaks inside words ("Co/ffe/e").

- [ ] Use one column at accessibility sizes.
- [ ] Allow several lines there.
- [ ] Scale the chart heights as [`DialingInChartView.swift`](../../coffee-journey/coffee-journey/Views/Coffee/Charts/DialingInChartView.swift) does.

### X13: Make confirmation sheets readable at large text sizes

**Medium · Effort S** · Review: [X13](../code-review.md#x13-confirmation-sheets-cut-off-their-content-at-large-text-sizes)

**Where:** [`SheetCoordinatorView.swift:59-75`](../../coffee-journey/coffee-journey/Presentation/SheetCoordinatorView.swift#L59-L75), [`ConfirmEmptyingModalView.swift:22`](../../coffee-journey/coffee-journey/Views/Coffee/ConfirmEmptyingModalView.swift#L22), [`ConfirmCalibrationModalView.swift:21`](../../coffee-journey/coffee-journey/Views/Coffee/ConfirmCalibrationModalView.swift#L21)

**Problem:** Both sheets have one fixed height and don't scroll. The sheet for emptying a coffee shows "Bea… 13… → 0.…", so users confirm something they can't read.

- [ ] Put the content in a `ScrollView`.
- [ ] Add `.large` as a second height.
- [ ] Stack the values at accessibility sizes.

### X14: Offer brew actions without swiping, and ask before deleting

**Medium · Effort S** · Review: [X14](../code-review.md#x14-some-brew-actions-exist-only-as-swipes-and-a-full-swipe-deletes)

**Where:** [`BrewHistoryView.swift:145-175`](../../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L145-L175), [`MaintenanceTemplateForm.swift:36-44`](../../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L36-L44)

**Problem:** Calibrating from a brew and deleting one have no visible control. A full swipe deletes a brew without asking. The beans and counts come back since A4 was fixed, but the brew itself is lost. Maintenance steps can only be reordered by dragging.

- [ ] Add a context menu or menu button to each brew.
- [ ] Use `allowsFullSwipe: false` and ask before deleting, as for coffees, recipes and equipment.
- [ ] Offer an `EditButton` or "Move up" and "Move down" for maintenance steps.

### X15: Explain why a form can't be saved

**Medium · Effort S** · Review: [X15](../code-review.md#x15-forms-do-not-explain-why-they-cannot-be-saved)

**Where:** [`BrewDrinkModalView.swift:137`](../../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L137), [`CoffeeFormView.swift:31-34`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L31-L34), [`RecipeFormContent.swift:113-116`](../../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L113-L116), [`EquipmentFormView.swift:92`](../../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L92)

**Problem:** Buttons are disabled without a reason, and required fields are not marked. If a coffee has no recipe, the brew sheet shows an empty picker and a disabled "Next". Maintenance steps already explain a missing title.

- [ ] Show "Add a recipe first" with a button in the brew sheet.
- [ ] Mark required fields.
- [ ] Announce the duplicate messages with `AccessibilityNotification.Announcement`.

### M2: Show the recipe title once the heading is really gone

**Medium · Effort S** · Review: [M2](../code-review.md#m2-show-the-recipe-title-once-the-heading-is-really-gone)

**Where:** [`RecipeDetailsView.swift:85-89`](../../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeDetailsView.swift#L85-L89)

**Problem:** The title appears in the bar after a fixed 60 points of scrolling, but the heading grows with its length and the text size. With two lines, the title appears twice while half of the heading is still visible.

- [ ] Observe the heading itself with `.onScrollVisibilityChange(threshold: 0.01)`.
- [ ] Check fast scrolling on the page.

## 2. Reading and contrast

### X6: Say what the icons in shelf rows mean

**Medium · Effort S** · Review: [X6](../code-review.md#x6-shelf-rows-leave-out-what-their-icons-mean)

**Where:** [`CoffeeShelfEntryView.swift:31-32`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L31-L32), [`CoffeeShelfEntryView.swift:107-119`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L107-L119), [`EquipmentShelfEntryView.swift:28-34`](../../coffee-journey/coffee-journey/Views/Equipment/EquipmentShelfEntryView.swift#L28-L34)

**Problem:** Whether beans are resting, at their peak or stale is shown only by a symbol and a colour. The date and the percentage have no context either, so VoiceOver users hear roughly "2 weeks ago, 180 g, 72 %".

- [ ] Add labels such as "Roasted 2 weeks ago, at peak", "72 % of beans left" and "Last maintained 2 weeks ago".

### X7: Show the roast level as text

**Medium · Effort S** · Review: [X7](../code-review.md#x7-the-roast-level-is-shown-only-by-colour)

**Where:** [`CoffeeBagIndicator.swift:24-36`](../../coffee-journey/coffee-journey/Views/Components/CoffeeBagIndicator.swift#L24-L36), [`RoastCategory+Color.swift:12-14`](../../coffee-journey/coffee-journey/Views/Components/RoastCategory+Color.swift#L12-L14), [`CoffeeDetailsHeaderView.swift:40-88`](../../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsHeaderView.swift#L40-L88)

**Problem:** Light, medium and dark roasts differ only in the colour of the bag and background. The light bag has a contrast of only 2.35:1 on white.

- [ ] Add a "Roast" row to the coffee page.
- [ ] Include the level in the label of the shelf row.

### X9: Strengthen faint text colours

**Medium · Effort M** · Review: [X9](../code-review.md#x9-several-text-colours-are-too-faint)

**Problem:** The roast date becomes *more* transparent the earlier it is in the fading phase. Other colours are too light for text in light mode. WCAG asks for at least 4.5:1 for normal text.

| Where | Used for | Light | Dark |
| --- | --- | --- | --- |
| [`CoffeeShelfEntryView.swift:139`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L139) | Beans 35–44 days old | 1.8 | 2.1 |
| [`CoffeeShelfEntryView.swift:140`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L140) | 45–59 days | 2.2 | 2.6 |
| [`CoffeeShelfEntryView.swift:141`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L141) | 60–67 days | 3.4 | 4.2 |
| [`CoffeeShelfEntryView.swift:102`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L102), [`CoffeeShelfEntryView.swift:133`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L133) | Low supply, resting beans | 3.3 | 10.1 |
| [`MaintenanceTemplateForm.swift:50`](../../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceTemplateForm.swift#L50) | "New Step" | 2.2 | 8.4 |
| [`CoffeeFormView.swift:33`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L33), [`RecipeFormContent.swift:115`](../../coffee-journey/coffee-journey/Views/Coffee/Details/RecipeFormContent.swift#L115) | Error messages | 3.6 | 5.0 |
| [`RangeBar.swift:69`](../../coffee-journey/coffee-journey/Views/Components/RangeBar.swift#L69), [`RecipeRow.swift:22`](../../coffee-journey/coffee-journey/Views/Components/RecipeRow.swift#L22) | Sweet spot sparkles | 1.5 | 12.1 |

- [ ] Use `semanticNegative` at full strength for fading beans (5.4 and 6.4), and let the symbol show the phase.
- [ ] Use it for error messages too.
- [ ] Darken the warning colour in light mode.
- [ ] Use the accent colour for "New Step".
- [ ] Find a more visible colour for the sparkles in light mode.

### X10: Support Increase Contrast

**Medium · Effort S** · Review: [X10](../code-review.md#x10-the-apps-colours-ignore-increase-contrast)

**Where:** `Assets.xcassets`, [`CornerLightBackground.swift`](../../coffee-journey/coffee-journey/Views/Components/CornerLightBackground.swift)

**Problem:** The seven colour sets have a light and a dark version, but none for Increase Contrast. The accent colour stays at 4.7:1 and the warning colour at 3.3:1.

- [ ] Add high-contrast versions with a ratio of about 7:1.
- [ ] Remove the background gradient when the setting is on.

### X11: Combine tables into fewer VoiceOver stops

**Medium · Effort S** · Review: [X11](../code-review.md#x11-tables-are-split-into-many-small-voiceover-stops)

**Where:** [`BrewHistoryView.swift:84-142`](../../coffee-journey/coffee-journey/Views/Coffee/Details/BrewHistoryView.swift#L84-L142), [`BrewSummaryGrid.swift:29-36`](../../coffee-journey/coffee-journey/Views/Components/BrewSummaryGrid.swift#L29-L36), [`ConfirmCalibrationModalView.swift:27-39`](../../coffee-journey/coffee-journey/Views/Coffee/ConfirmCalibrationModalView.swift#L27-L39), [`CoffeeDetailsHeaderView.swift:41-87`](../../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsHeaderView.swift#L41-L87), [`EquipmentHeaderView.swift:18-65`](../../coffee-journey/coffee-journey/Views/Equipment/Details/EquipmentHeaderView.swift#L18-L65)

**Problem:** Labels, icons and values are separate elements. One brew in the history has an estimated 28 stops. In the calibration sheet, nothing connects a value to its "Current" or "New" column.

- [ ] Combine each row into one element and hide its icons.
- [ ] Give calibration rows a full label, such as "Beans: currently 18.2 to 18.6 grams, new 18.4 grams".

## 3. Smaller improvements

### X16: Name the rating slider "Rating"

**Low · Effort S** · Review: [X16](../code-review.md#x16-the-coffee-rating-slider-is-named-after-its-value)

**Where:** [`CoffeeFormView.swift:54-61`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L54-L61)

**Problem:** The slider's label is its value, for example "3.0".

- [ ] Use "Rating" as the label and "3.5 out of 5" as the accessibility value.

### X17: Announce steps and successful saves

**Low · Effort S** · Review: [X17](../code-review.md#x17-steps-and-successful-saves-are-not-announced)

**Where:** [`BrewDrinkModalView.swift:122-194`](../../coffee-journey/coffee-journey/Views/Coffee/BrewDrinkModalView.swift#L122-L194), [`AddCoffeeModalView.swift:75`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/AddCoffeeModalView.swift#L75)

**Problem:** "Next" replaces the page without moving the VoiceOver focus. The thumbs buttons also save and close the sheet, but nothing says so.

- [ ] Move the focus with `@AccessibilityFocusState`.
- [ ] Add the hint "Saves the brew" and announce "Brew saved".

### X18: Speak symbols and short units properly

**Low · Effort S** · Review: [X18](../code-review.md#x18-symbols-and-short-units-may-be-read-out-badly)

**Where:** [`RecipeRow.swift:40-54`](../../coffee-journey/coffee-journey/Views/Components/RecipeRow.swift#L40-L54), [`CoffeeDetailsHeaderView.swift:24-34`](../../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsHeaderView.swift#L24-L34), [`CoffeeShelfEntryView.swift:100`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeShelfEntryView.swift#L100), [`FormattedValueText.swift:33`](../../coffee-journey/coffee-journey/Views/Components/FormattedValueText.swift#L33)

**Problem:** Arrows, tildes, slashes and ratios stand in for words, as in `18 g → 36 g · 1:2.0`. How VoiceOver reads them was not tested.

- [ ] Add spoken labels, for example "18 grams in, 36 grams out, ratio 1 to 2".

### X19: Mark headings as headings

**Low · Effort S** · Review: [X19](../code-review.md#x19-some-headings-are-not-marked-as-headings)

**Where:** [`CoffeeDetailsView.swift:36`](../../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L36), [`CoffeeDetailsView.swift:177`](../../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L177), [`EquipmentDetailsView.swift:31`](../../coffee-journey/coffee-journey/Views/Equipment/Details/EquipmentDetailsView.swift#L31), [`StatsSection.swift:49`](../../coffee-journey/coffee-journey/Views/Stats/StatsSection.swift#L49)

**Problem:** These texts look like headings but don't have the heading trait, so VoiceOver users can't jump between them.

- [ ] Add `.accessibilityAddTraits(.isHeader)`.

### X20: Enlarge small buttons

**Low · Effort S** · Review: [X20](../code-review.md#x20-some-buttons-are-too-small)

**Where:** [`ChecklistRow.swift:18-38`](../../coffee-journey/coffee-journey/Views/Components/ChecklistRow.swift#L18-L38), [`CoffeeDetailsView.swift:43`](../../coffee-journey/coffee-journey/Views/Coffee/Details/CoffeeDetailsView.swift#L43), [`ConsumptionSection.swift:122-128`](../../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L122-L128)

**Problem:** Their touch area is only about one line of text high. In the checklist, the empty space beside a step may not react.

- [ ] Set a minimum height of 44 points and add `.contentShape(.rect)`.

### X21: Make chart colours easier to tell apart

**Low · Effort M** · Review: [X21](../code-review.md#x21-charts-rely-on-faint-or-similar-colours)

**Where:** [`ConsumptionSection.swift:42`](../../coffee-journey/coffee-journey/Views/Stats/ConsumptionSection.swift#L42), [`BeanAgeChartView.swift:70-71`](../../coffee-journey/coffee-journey/Views/Coffee/Charts/BeanAgeChartView.swift#L70-L71), [`DialingInChartView.swift:73-75`](../../coffee-journey/coffee-journey/Views/Coffee/Charts/DialingInChartView.swift#L73-L75)

**Problem:** The "Bought" bars have a contrast of 1.7:1. Good and bad brews in "Best by Bean Age" differ by only 1.6:1 in light mode. The spoken text of the dialing-in chart leaves out the date.

- [ ] Use a darker grey for "Bought".
- [ ] Separate good and bad with a gap or pattern.
- [ ] Add the date and a one-sentence summary to the dialing-in chart.

### X22: Give controls clear names

**Low · Effort S** · Review: [X22](../code-review.md#x22-some-controls-have-misleading-names)

**Where:** [`EquipmentDetailsView.swift:60`](../../coffee-journey/coffee-journey/Views/Equipment/Details/EquipmentDetailsView.swift#L60), [`MaintenanceView.swift:51`](../../coffee-journey/coffee-journey/Views/Equipment/Details/MaintenanceView.swift#L51), [`EquipmentFormView.swift:77`](../../coffee-journey/coffee-journey/Views/Equipment/EquipmentFormView.swift#L77), [`CoffeeFormView.swift:65`](../../coffee-journey/coffee-journey/Views/Coffee/Shelf/CoffeeFormView.swift#L65)

**Problem:** "Add Maintenance" either sets up a checklist or opens it, and the checklist is titled "Maintenance Template". The notes field for equipment is called "Tasting notes, brew methods, etc.", and field names disappear once text is entered.

- [ ] Use "Set Up Maintenance" and "Log Maintenance".
- [ ] Name the field "Notes", use `prompt:` for the example, and add visible labels to the text fields.

### X23: Allow landscape

**Low · Effort M** · Review: [X23](../code-review.md#x23-the-app-is-locked-to-portrait)

**Where:** [`project.pbxproj:403`](../../coffee-journey/coffee-journey.xcodeproj/project.pbxproj#L403), [`project.pbxproj:442`](../../coffee-journey/coffee-journey.xcodeproj/project.pbxproj#L442)

**Problem:** iPhones only get the portrait orientation. People whose phone is mounted sideways, for example on a wheelchair, can't rotate the app.

- [ ] Allow landscape.
- [ ] Test every sheet, because their heights are a share of the screen.

## 4. Test on a real iPhone

These could not be checked in the simulator. They make the most sense after groups 1 and 2.

- [ ] How VoiceOver reads the steppers, units, ratios and charts, and where the focus goes after "Next" and after a sheet closes.
- [ ] Logging a complete brew with Voice Control and with Switch Control.
- [ ] The contrast of text on glass and materials, such as the thumbs buttons in dark mode.
- [ ] Whether the keyboard can be closed from the notes fields.
