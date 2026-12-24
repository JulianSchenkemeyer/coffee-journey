# NNNN: Target the newest iOS release

- **Status:** Proposed
- **Date:** 2026-12-24

## Context

The app targeted iOS 26.0. The Stats tab reads the fold of the iPhone Duo through `GeometryProxy.reservedRegions(kind: .division)`, which is only available from iOS 27.1. Supporting older versions meant guarding such calls with `#available` checks.

## Decision

The app and its tests target the newest iOS release, currently iOS 27.3. New system APIs are used directly, without availability checks.

## Alternatives considered

Not recorded.

## Consequences

- Code can use any API of the current SDK without `#available` checks or fallbacks for older versions.
- Devices that can't run iOS 27.3 can't install or update the app.
- Moving to a newer SDK means deciding whether to raise the deployment target again.
