# 0006: Present screens through coordinators and routers

- **Status:** Accepted
- **Date:** 2026-02-09 (written down on 2026-12-23)

## Context

Views used to hold the state for the sheets and pages they opened, and forms showed their own error messages. The same sheet can be needed in several places. For example, a brew can be started from the shelf and from the coffee details.

Sheets, pages and alerts should be easy to reuse. Views should also not know too much about how and where they are used in a flow.

## Decision

Views say what should be shown, and a shared object from the environment takes care of showing it:

- **Sheets:** `SheetCoordinator` holds the active sheet for the whole app.
- **Pages:** each tab has its own `Router`, so the tabs keep separate navigation state. Added on 2026-02-10.
- **Error alerts:** views pass errors to `AlertCoordinator`. The main screen and each sheet have their own, so an alert appears above the sheet that caused it. Added on 2026-03-07.

Delete confirmations are not part of this. They are local alerts in the views that delete something.

## Alternatives considered

- **Keep the state in each view:** this was the previous approach. Every view that opens a sheet or page has to repeat the code and know how to build the target screen.

## Consequences

- A sheet or page can be opened from anywhere with one call.
- Errors look the same across the app.
- Every new sheet or page needs an enum case and a mapping to its view.
- Only one sheet can be active, so a sheet cannot open a second one on top of itself through the coordinator.
- If a router or coordinator is not injected, a default object is used and nothing is shown. Use cases crash in the same situation ([ADR 0003](0003-inject-use-cases-as-closures.md)).
