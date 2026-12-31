//
//  BrewDrink.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 20.11.25.
//
import Foundation

struct BrewDrink {
    let recordBrew: RecordBrew
    let updateRecipeFromBrew: UpdateRecipeFromBrew
    let incrementEquipmentUses: IncrementEquipmentUses
    let transaction: any PersistenceTransaction

    // Records the brew and returns the recipe ranges it widened, if any.
    @discardableResult
    func callAsFunction(request: BrewRequest) async throws -> RecipeRangeExpansion {
        try await transaction.perform {
            // Steppers add up rounding errors, so 18.5 can arrive as 18.500000000000007.
            let brew = Brew(
                date: .now,
                beanAge: request.coffee.beanAge,
                amountCoffee: request.amountCoffee.roundTo(places: 1),
                grindSetting: request.grindSetting.roundTo(places: 1),
                temperature: request.temperature,
                extractionTime: request.extractionTime,
                taste: request.taste,
                output: request.output.roundTo(places: 1),
                rating: request.rating,
                clarity: request.clarity
            )

            let recipe = request.recipe
            let expansion = try updateRecipeFromBrew(recipe: recipe, brew: brew)
            brew.recipe = recipe

            if let grinder = recipe.grinder, let brewer = recipe.brewer {
                try incrementEquipmentUses(equipment: grinder)
                try incrementEquipmentUses(equipment: brewer)
            }

            try recordBrew(brew: brew, coffee: request.coffee)
            return expansion
        }
    }
}
