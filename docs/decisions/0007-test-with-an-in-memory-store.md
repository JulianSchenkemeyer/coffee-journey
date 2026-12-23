# 0007: Test with an in-memory store instead of mocks

- **Status:** Accepted
- **Date:** 2026-03-08 (written down on 2026-12-23)

## Context

Use cases and repositories need tests, and previews need data to show. Dependency injection makes it possible to use mocks for both ([ADR 0003](0003-inject-use-cases-as-closures.md)), and the first form previews did so. Previews switched to an in-memory store on 2025-11-20. The same question came up for tests when the test target was added in March 2026.

## Decision

Tests and previews run the real use cases and repositories against a SwiftData store in memory. New tests follow the same approach.

- Mocks are reserved for cases the in-memory store cannot produce, such as a failed save.
- Migration tests use a store on disk, because they have to open an existing store with a newer schema.

## Alternatives considered

- **Mock repositories:** they would hide behaviour that matters, such as delete rules, predicates and rollbacks. They would also have to be updated whenever a repository changes.

## Consequences

- Tests cover the use cases together with the real persistence code.
- Previews also work for views that read with `@Query`, which needs a real store.
- A bug in a repository can make use case tests fail as well, so the cause can be less obvious.
- Tests depend on SwiftData, as the views do.
- We found no way to make the in-memory store fail on demand, so no test covers a `PersistenceError` yet. This is listed as a [possible improvement](../improvements.md#test-failed-saves).
