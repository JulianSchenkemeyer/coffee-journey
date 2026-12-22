//
//  BrewDrink.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 20.11.25.
//
import Foundation

@MainActor struct BrewDrink {
    let recordBrew: RecordBrew
    let updateRecipeFromBrew: UpdateRecipeFromBrew
    let incrementEquipmentUses: IncrementEquipmentUses
    let transaction: any PersistenceTransaction

    // Records the brew and returns the recipe ranges it widened, if any.
    @discardableResult
    func callAsFunction(coffee: Coffee, brew: Brew, recipe: Recipe) async throws -> RecipeRangeExpansion {
        try await transaction.perform {
            let expansion = try updateRecipeFromBrew(recipe: recipe, brew: brew)
            brew.recipe = recipe

            if let grinder = recipe.grinder, let brewer = recipe.brewer {
                try incrementEquipmentUses(equipment: grinder)
                try incrementEquipmentUses(equipment: brewer)
            }

            try recordBrew(brew: brew, coffee: coffee)
            return expansion
        }
    }
}
