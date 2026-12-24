# 0009: Fix a recipe's equipment after creation

- **Status:** Accepted
- **Date:** 2026-12-24

## Context

[ADR 0001](0001-identify-recipes-by-equipment-pair.md) identifies a recipe by its brewer and grinder, but the edit form still allowed both to be changed.

A brew does not store the equipment it was made with. It looks it up through its recipe. Changing the pair therefore made all earlier brews claim the new equipment, changed the favorite equipment in the stats and mixed grind settings from two different scales in one recipe.

## Decision

A recipe keeps the brewer and grinder it was created with.

- **All recipes:** this also applies to a recipe without brews.
- **Use case:** `UpdateRecipeRequest` has no brewer or grinder, so `UpdateRecipe` cannot change them.
- **Form:** when editing, the brewer and grinder are shown but cannot be picked.
- **Deleted equipment:** an empty brewer or grinder cannot be filled again, and the recipe can no longer be edited in the form.

## Alternatives considered

- **Keep the pair editable:** changing the equipment would make the collected data unreliable.
- **Allow filling a slot whose equipment was deleted:** the recipe would stay editable, but its old brews would show the newly chosen equipment. The reasons for not choosing it were not recorded.
- **Store the equipment on each brew:** this needs a new schema version. It was not part of this decision and remains possible.

## Consequences

- Earlier brews keep the equipment they were made with, as long as the recipe and the equipment exist.
- Using other equipment, or correcting a wrong choice, requires a new recipe.
- Only `CreateRecipe` has to check for duplicate pairs. This replaces the check in `UpdateRecipe` that ADR 0001 describes.
- Brews still lose their equipment when their recipe or the equipment is deleted.
- Pairs that were changed before this decision cannot be recovered.
