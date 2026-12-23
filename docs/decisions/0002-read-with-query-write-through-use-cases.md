# 0002: Read with @Query, write through use cases

- **Status:** Accepted
- **Date:** 2025-11-08 (written down on 2026-12-23)

## Context

Views need to show stored data and stay up to date when it changes. SwiftData offers `@Query` for this, which works directly inside SwiftUI views.

Changes to the data come with rules. For example, a brewer and grinder pair must be unique per coffee, and a thumbs-up brew widens the recipe's ranges. These rules need one place where they can be tested without a view.

## Decision

- **Reads:** views load models with `@Query` or by following relationships such as `coffee.brews`.
- **Writes:** views call a use case, which applies the rules and saves through a repository. Views don't change or save models themselves.

## Alternatives considered

- **Put a layer between the views and SwiftData for reads as well:** we would have had to rebuild the automatic updates that `@Query` provides. At the time, this felt like working against SwiftUI.

## Consequences

- Views update automatically when a use case saves a change.
- Rules for changing data are in one place and can be tested without the UI.
- Views depend directly on SwiftData, so replacing it would also affect the UI.
- Some filters and sort orders live in views, where they are harder to test.
- Models are mutable, so the compiler does not stop a view from changing one directly. We have to follow the rule ourselves.
