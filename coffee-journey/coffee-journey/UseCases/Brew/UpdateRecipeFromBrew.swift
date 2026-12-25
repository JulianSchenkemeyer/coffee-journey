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
    // Every brew marks the recipe as last used, but thumbs-down brews never change its ranges.
    @discardableResult
    func callAsFunction(recipe: Recipe, brew: Brew) throws -> RecipeRangeExpansion {
        recipe.lastUsed = .now

        guard brew.rating == .thumbsUp else {
            _ = try recipeRepository.update(recipe)
            return .none
        }

        // Recipes saved before values were rounded may hold limits like 18.500000000000007.
        // Without this, brewing with the suggested 18.5 would count as widening the range.
        let limits: [ReferenceWritableKeyPath<Recipe, Double>] = [
            \.minAmountBeans, \.maxAmountBeans, \.minGrindSetting, \.maxGrindSetting, \.minOutput, \.maxOutput
        ]
        for limit in limits {
            recipe[keyPath: limit] = recipe[keyPath: limit].roundTo(places: 1)
        }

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
