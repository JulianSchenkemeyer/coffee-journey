# 0004: Save multi-step changes in a transaction

- **Status:** Accepted
- **Date:** 2026-05-31 (written down on 2026-12-23)

## Context

Saving a brew changes the recipe, the equipment and the coffee. `BrewDrink` is made up of smaller use cases for this, and each of them saved its own change. If a later step failed, the earlier changes were already stored. We wanted to prevent such half-saved data before it became a problem.

## Decision

Actions with several steps that must succeed together run inside `PersistenceTransaction.perform`.

- All repositories share one `SwiftDataPersistenceContext`. Outside a transaction, each repository call saves immediately.
- Inside a transaction, these saves are held back. The transaction saves once at the end, or rolls back if a step throws.
- A nested transaction joins the outer one.

`perform` has been async since 2026-06-03. Nothing inside today's transactions needs this. It prepares for a possible move away from SwiftData, which is not currently planned.

## Alternatives considered

None were recorded. Whether a simpler approach would be enough is listed as a [possible improvement](../improvements.md#simplify-transactions).

## Consequences

- A failed step no longer leaves half-saved data.
- Small use cases can be combined without knowing whether they run in a transaction.
- Whether a repository call saves depends on a task-local flag, so it is not visible in the call itself.
- Work started with `Task.detached` inside a transaction does not see the flag and saves immediately.
- A rollback discards all unsaved changes in the shared context, not only those from the transaction.
- Transactions should not wait on real async work for now. While one is waiting, another action could save its unfinished changes.
- Use cases that run a transaction are async, so views have to call them from a `Task`.
- Only the transaction is prepared for another store. The repository methods are synchronous, and views read from SwiftData directly ([ADR 0002](0002-read-with-query-write-through-use-cases.md)).
