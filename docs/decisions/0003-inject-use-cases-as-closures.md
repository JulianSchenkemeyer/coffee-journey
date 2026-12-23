# 0003: Inject use cases as structs of closures

- **Status:** Accepted
- **Date:** 2025-10-26 (written down on 2026-12-23)

## Context

Views need to trigger actions such as creating a recipe or saving a brew. They should not contain business logic or know how an action is carried out. It should also be easy to swap an action for a mock version in tests and previews.

## Decision

Views get their actions through dependency injection:

- Each action is its own struct, such as `CreateRecipe`, and receives its repositories through its initializer.
- The actions of one area are bundled into a struct of closures, such as `RecipeUseCases`.
- Views read the bundle from the SwiftUI environment. `UseCaseFactory` creates the real bundles.

At first, one `UseCases` struct covered the whole app. It was split by area on 2026-02-16 to keep it organised.

## Alternatives considered

None were recorded.

## Consequences

- Views and business logic are cleanly separated. A view only sees the actions it can call, not the repositories behind them.
- A single action can be replaced with a closure, without a protocol or a mock type. The first form previews did this. Since 2025-11-20, previews use the real use cases with an in-memory store instead, and so do the tests.
- Closures have no argument labels. The type of `checkExists` is `(String, String, Coffee?)`, which does not say which string is the name and which is the roaster.
- Adding an action means changing the bundle, its factory and its environment default.
- A missing injection is not a compiler error. The environment defaults call `fatalError`, so the app crashes when the action is used.
