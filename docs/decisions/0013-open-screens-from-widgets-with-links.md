# 0013: Open screens from widgets with links

- **Status:** Accepted
- **Date:** 2027-01-02

## Context

A tap on a widget or a Live Activity should lead to the screen that matches its content, such as a form or the page of a coffee. Until now, no screen of the app could be opened from outside.

iOS offers two ways: links, and intents from the App Intents framework. Apple documents links for opening a screen from a widget or a Live Activity, and App Intents for performing an action. Some features are only possible with App Intents, such as controls for the Lock Screen and Control Center, starting a Live Activity without opening the app, and widgets that can be configured.

The app can also be opened this way while a sheet is open. Only one sheet can be active ([ADR 0006](0006-present-screens-through-coordinators-and-routers.md)), and a form keeps what was typed only as long as it is open.

## Decision

- Widgets and Live Activities open screens with links. They use `Link` or `widgetURL`, and the app handles them with `onOpenURL`.
- App Intents are used only where a feature needs them, not for opening screens from a widget.
- If an intent has to open a screen as well, it calls the same code as the link.
- A link never replaces an open sheet. The sheet stays as it is, and the link does nothing else.
- A link to a page also does nothing in two more cases. Added on 2027-01-02:
  - **While a coffee is being edited:** this form is a page instead of a sheet, but leaving it would discard what was typed as well.
  - **While an alert is open:** it would stay open above the new page. An alert to delete a recipe then seems to belong to the wrong coffee.

## Alternatives considered

- **Use App Intents for opening screens too:** there would be only one way into the app, and the actions could also be offered in Siri and Shortcuts. But in a widget only buttons and toggles can perform an intent, so a tap on the widget itself still needs a link. An intent also takes more setup: it has to belong to the app and the widget target, and to deliver one to a SwiftUI view at launch, Apple requires the app to declare support for multiple scenes.
- **Ask whether to discard the open sheet:** the link would always have a visible effect. But the shared alerts only show errors, so this needs extra work, and it also interrupts when the open sheet is the one the link leads to.

## Consequences

- A widget that opens another screen only needs another link.
- With links and intents, there can be two ways to the same screen. They only stay consistent if both call the same code.
- A link seems to do nothing if a sheet is open. If this turns out to be confusing, asking first can be added.
- A link to a certain coffee or piece of equipment needs an identifier that can be written into a URL. Apple notes that a decoded `PersistentIdentifier` doesn't equal one from the store, so it can't simply be used for this.
