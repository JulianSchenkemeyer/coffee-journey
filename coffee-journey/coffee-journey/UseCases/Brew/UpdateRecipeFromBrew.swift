//
//  UpdateRecipeFromBrew.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 03.05.26.
//

import Foundation

@MainActor struct UpdateRecipeFromBrew {
    let recipeRepository: RecipeRepository

    // Widens the recipe's ranges to include a thumbs-up brew and reports which ones grew.
    // Thumbs-down brews never affect the recipe.
    @discardableResult
    func callAsFunction(recipe: Recipe, brew: Brew) throws -> RecipeRangeExpansion {
        guard brew.rating == .thumbsUp else { return .none }

        recipe.lastUsed = .now

        // Moves the min or max out to `value` if it lies outside; returns `parameter` if either moved.
        func widen<Value: Comparable>(
            _ parameter: RecipeRangeExpansion.Parameter,
            _ min: ReferenceWritableKeyPath<Recipe, Value>,
            _ max: ReferenceWritableKeyPath<Recipe, Value>,
            toInclude value: Value
        ) -> RecipeRangeExpansion.Parameter? {
            if value < recipe[keyPath: min] {
                recipe[keyPath: min] = value
            } else if value > recipe[keyPath: max] {
                recipe[keyPath: max] = value
            } else {
                return nil
            }
            return parameter
        }

        let expanded = [
            widen(.amountBeans, \.minAmountBeans, \.maxAmountBeans, toInclude: brew.amountCoffee),
            widen(.grindSetting, \.minGrindSetting, \.maxGrindSetting, toInclude: brew.grindSetting),
            widen(.temperature, \.minTemperature, \.maxTemperature, toInclude: brew.temperature),
            widen(.extractionTime, \.minExtractionTime, \.maxExtractionTime, toInclude: brew.extractionTime),
            widen(.output, \.minOutput, \.maxOutput, toInclude: brew.output),
        ].compactMap { $0 }

        _ = try recipeRepository.update(recipe)
        return RecipeRangeExpansion(parameters: Set(expanded))
    }
}
