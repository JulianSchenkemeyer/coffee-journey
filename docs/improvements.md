# Possible improvements

Ideas that are worth a closer look but are neither decided nor planned. When one is decided, record it as an [ADR](decisions/README.md) and remove it from this list.

## Simplify transactions

**Today:** `PersistenceTransaction` uses a task-local flag to hold back the saves of all repositories, and it is async although nothing needs that yet ([ADR 0004](decisions/0004-save-multi-step-changes-in-a-transaction.md)).

**Question:** would a simpler approach protect against half-saved data just as well?

**Options to compare:**

- Repositories only stage changes, and each use case saves once at the end.
- Use SwiftData's own `ModelContext.transaction`. Check first how it behaves when a step throws, and whether it works with nested use cases.
- Keep the current design, but make `perform` synchronous again. This would prevent other actions from saving in the middle of a transaction.

## Test failed saves

**Today:** tests run against an in-memory store, which we could not get to fail on demand. No test checks that a failed operation throws a `PersistenceError` ([ADR 0007](decisions/0007-test-with-an-in-memory-store.md)).

**Question:** how can tests trigger a failure without replacing the real store everywhere?

**Options to compare:**

- Pass the save action into `SwiftDataPersistenceContext`, with the real save as the default. A test can then pass one that throws. This would cover the error handling in the repositories and the transaction.
- Write a small repository for tests that throws. The repositories are already protocols, so this needs no change to the app, but it only covers how use cases react to an error.
- Open a store on disk with `ModelConfiguration(allowsSave: false)`. Check first whether saving then throws an error that a test can catch.
