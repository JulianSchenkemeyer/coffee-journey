# Architecture decisions

This folder collects architecture decision records (ADRs). Each one describes a single decision, the reasons for it and what follows from it.

| ADR | Decision | Status |
| --- | --- | --- |
| [0001](0001-identify-recipes-by-equipment-pair.md) | Identify recipes by their equipment pair | Accepted |
| [0002](0002-read-with-query-write-through-use-cases.md) | Read with `@Query`, write through use cases | Accepted |
| [0003](0003-inject-use-cases-as-closures.md) | Inject use cases as structs of closures | Accepted |
| [0004](0004-save-multi-step-changes-in-a-transaction.md) | Save multi-step changes in a transaction | Accepted |
| [0005](0005-define-models-in-versioned-schemas.md) | Define models in versioned schemas | Accepted |
| [0006](0006-present-screens-through-coordinators-and-routers.md) | Present screens through coordinators and routers | Accepted |
| [0007](0007-test-with-an-in-memory-store.md) | Test with an in-memory store instead of mocks | Accepted |
| [0008](0008-target-the-newest-ios-release.md) | Target the newest iOS release | Accepted |
| [0009](0009-fix-a-recipes-equipment-after-creation.md) | Fix a recipe's equipment after creation | Accepted |
| [0010](0010-copy-the-store-before-migrating.md) | Copy the store before migrating, and recover instead of crashing | Accepted |
| [0011](0011-move-the-business-logic-into-a-package.md) | Move the business logic into a package | Accepted |
| [0012](0012-share-the-store-through-an-app-group.md) | Share the store with widgets through an app group | Accepted |
| [0013](0013-open-screens-from-widgets-with-links.md) | Open screens from widgets with links | Accepted |

## Adding a decision

Write an ADR when a choice is hard to reverse, affects several parts of the app or would make a future reader ask "why?".

1. Copy [template.md](template.md) to `NNNN-short-title.md` and fill it in. Keep `NNNN` as a placeholder in the file name, the heading and any links while you work on the branch.
2. If the decision changes how the app is built, update the [architecture overview](../architecture.md).
3. Just before merging, update the branch from `main` and replace `NNNN` with the next free number. Then add the ADR to the table above.

Assigning the number last keeps parallel branches from using the same one. An ADR that is on `main` keeps its number.

An ADR is `Proposed`, `Accepted` or `Superseded by NNNN`. Don't rewrite an accepted ADR when a decision changes. Write a new one and mark the old one as superseded.
