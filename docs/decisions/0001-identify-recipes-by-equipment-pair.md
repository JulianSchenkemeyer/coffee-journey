# 0001: Identify recipes by their equipment pair

- **Status:** Accepted
- **Date:** 2026-11-04

## Context

Recipes had a free-text name in addition to a brewer and a grinder. We wanted a recipe to mean "the parameter ranges for this equipment pair on this coffee", which makes the name unnecessary.

Without a name, three questions needed an answer: whether a pair can occur more than once per coffee, what happens when equipment is deleted, and what to do with existing recipes that share a pair or have no equipment.

## Decision

A recipe is identified by its brewer and grinder. `Recipe.name` is removed.

- **Uniqueness:** each pair can occur only once per coffee. The form warns about a duplicate, and `CreateRecipe` and `UpdateRecipe` reject it with `RecipeError.duplicateEquipmentPair`.
- **Deleted equipment:** recipes are kept and show "Unknown Brewer" or "Unknown Grinder".
- **Existing data:** the migration from `SchemaV5` to `SchemaV6` merges recipes that share a pair on the same coffee. The most recently used recipe survives, its ranges widen to cover the others and it takes over their brews. Recipes with missing equipment are kept.

## Alternatives considered

- **Allow duplicate pairs:** without names, two recipes with the same pair could not be told apart.
- **Delete recipes together with their equipment, or block deleting equipment that is in use:** both were considered for deleted equipment. The reasons for not choosing them were not recorded.

## Consequences

- Creating or editing a recipe requires a brewer and a grinder, so equipment has to be added first.
- A coffee cannot have two recipes for the same equipment, for example a ristretto and a lungo.
- Recipe names are lost in the migration, and merged recipes cannot be separated again.
- `brewer` and `grinder` stay optional in the model, so code has to handle recipes with missing equipment.

The implementation steps are in [RecipeNameDeprecation.md](../plans/RecipeNameDeprecation.md).
