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
            // Steppers add up rounding errors, so 18.5 can arrive as 18.500000000000007.
            brew.amountCoffee = brew.amountCoffee.roundTo(places: 1)
            brew.grindSetting = brew.grindSetting.roundTo(places: 1)
            brew.output = brew.output.roundTo(places: 1)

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
