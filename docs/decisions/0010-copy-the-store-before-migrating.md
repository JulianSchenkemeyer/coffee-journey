# 0010: Copy the store before migrating, and recover instead of crashing

- **Status:** Accepted
- **Date:** 2026-12-25

## Context

[ADR 0005](0005-define-models-in-versioned-schemas.md) protects the collected data against failed model changes, but not against a migration that fails on the device. Until now, any error while opening the store crashed the app on every launch, without naming the cause. The only way out for most people would have been to delete the app, which also deletes the data.

A failed migration can leave the store changed: a custom stage may save before the error occurs. Trying again then starts from that changed store.

## Decision

- Before a migration, `ContainerFactory` copies the store with its `-wal` and `-shm` files into `MigrationBackup`, next to the store. Whether a migration is needed is decided by comparing the stored model with the current one.
- The copy is deleted as soon as the store has been opened, because it has no purpose after that. If a migration fails, the copy stays, and further attempts don't replace it. It is the last good state.
- If the copy cannot be made, the store is not migrated.
- If the store cannot be opened for any reason, the app shows `StoreRecoveryView` instead of crashing. It offers to try again and to export the store and its copy. Nothing on that screen changes or deletes data.

## Alternatives considered

- **Keep the latest copy, or one per schema version:** earlier states would stay available, but the copies would take up space without being needed after a successful migration.
- **Migrate even if the copy fails:** the app would stay usable, but without protection if the migration goes wrong.
- **Offer to start with an empty store:** brewing could be logged again right away, but the old data would have to be brought back by hand.
- **Only log the error:** the cause would be known, but the app would still crash on every launch.

## Consequences

- A failed migration no longer costs data, as long as the app is not deleted.
- During a migration, and after a failed one, the store needs about twice its space.
- The copy only helps if a migration fails with an error. If one succeeds but changes data wrongly, there is no copy to go back to. Tests have to catch that.
- If the store cannot be copied or opened, the app cannot be used until the cause is fixed. For a faulty migration this means a new version of the app.
- The app cannot restore the copy itself. It has to be exported and handled by hand.
- If an older app version is installed after a failed migration and used for a while, the next attempt does not make a new copy. The kept copy is then missing those brews, although the store has them.
- SwiftData reports only a general error for a failed migration. The recovery screen adds what Core Data logged in the same process, but reading that takes a moment and it may be missing.
- This does not protect against a lost device or a deleted app. The manual copies described in ADR 0005 are still needed for that.
