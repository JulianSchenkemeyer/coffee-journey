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

        var expanded: Set<RecipeRangeExpansion.Parameter> = []
        if widen(recipe, \.minAmountBeans, \.maxAmountBeans, toInclude: brew.amountCoffee) {
            expanded.insert(.amountBeans)
        }
        if widen(recipe, \.minGrindSetting, \.maxGrindSetting, toInclude: brew.grindSetting) {
            expanded.insert(.grindSetting)
        }
        if widen(recipe, \.minTemperature, \.maxTemperature, toInclude: brew.temperature) {
            expanded.insert(.temperature)
        }
        if widen(recipe, \.minExtractionTime, \.maxExtractionTime, toInclude: brew.extractionTime) {
            expanded.insert(.extractionTime)
        }
        if widen(recipe, \.minOutput, \.maxOutput, toInclude: brew.output) {
            expanded.insert(.output)
        }

        _ = try recipeRepository.update(recipe)
        return RecipeRangeExpansion(parameters: expanded)
    }

    // Moves the min or max out to `value` if it lies outside; returns whether either moved.
    private func widen<Value: Comparable>(
        _ recipe: Recipe,
        _ min: ReferenceWritableKeyPath<Recipe, Value>,
        _ max: ReferenceWritableKeyPath<Recipe, Value>,
        toInclude value: Value
    ) -> Bool {
        if value < recipe[keyPath: min] {
            recipe[keyPath: min] = value
            return true
        }
        if value > recipe[keyPath: max] {
            recipe[keyPath: max] = value
            return true
        }
        return false
    }
}
