# 0012: Share the store with widgets through an app group

- **Status:** Accepted
- **Date:** 2027-01-01

## Context

We want to add widgets. A widget runs in its own process and cannot reach the app's own folder, where the store has been so far. [ADR 0011](0011-move-the-business-logic-into-a-package.md) lets a widget reuse the business logic, but leaves access to the store open.

Moving the store puts the collected data at risk. According to Apple's documentation, SwiftData copies an existing store into the app group by itself as soon as the app has one. `ContainerFactory` would then look for an older schema in the new place, find no store there and not make the copy that [ADR 0010](0010-copy-the-store-before-migrating.md) requires before a migration.

## Decision

- The store moves into the app group `group.com.jschenkemeyer.coffee-journey`. Widgets get their own target, which belongs to the same group and uses `CoffeeCore`.
- Widgets read the shared store directly. They don't write to it and never migrate it. If the store doesn't have the current schema yet, they ask to open the app.
- The store is in `Library/Application Support/Store` inside the app group. This is where Apple recommends such files in an app's own folder, and Xcode can copy them from there.
- We set the location of the store ourselves and move it before it is opened. The old files are deleted only after the new store has been opened.
- If the store cannot be moved, the app shows the recovery screen from ADR 0010 and the old store stays as it is.

## Alternatives considered

- **Write a small summary file for the widgets:** the store could stay where it is, but every new widget would need its own data added to the file. Reading the store reuses the existing projections and leaves room for widgets that can be configured.
- **Keep the store in the root of the app group:** this was the first version. It worked, but on a device Xcode refuses access to everything outside `Library`, so the manual copies that ADR 0010 relies on were not possible. The simulator has no such limit, so it didn't show there.
- **Let SwiftData move the store:** this needs no code, but a migration could run without the copy from ADR 0010.
- **Let widgets write from the start:** buttons in a widget would be possible, but a second process would change the store while the app is open. This can be decided again when a widget needs it.

## Consequences

- Widgets can use projections such as `SupplyForecast` and `BeanFreshness` without extra data.
- The app group has to be in the entitlements of every target that opens the store. If it is missing, the app shows the recovery screen instead of an empty shelf.
- The name of the app group and the location of the store can't be changed without moving the data again.
- To copy the store from a device, run `xcrun devicectl device copy from` with `--domain-type appGroupDataContainer`.
- An earlier version of the app doesn't find the moved store and starts with an empty one. The current version ignores what is logged there, but doesn't delete it.
- If the migration after the move fails and an earlier version is then used for a while, those brews are lost. The current version continues with the moved store and deletes the old one once that is open.
- During the move, the data needs about twice its space.
- iOS ends an app that is suspended while it holds a lock on a file in the app group. Long writes in the background would need extra time from the system.
- After an update, a widget may run before the app has been opened. It can't show data until the app has migrated the store.
