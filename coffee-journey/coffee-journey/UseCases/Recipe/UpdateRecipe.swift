//
//  UpdateRecipe.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//
import Foundation
import SwiftData


@MainActor struct UpdateRecipe {
    let repository: RecipeRepository

    @discardableResult
    func callAsFunction(recipe: Recipe, request: UpdateRecipeRequest) throws -> Recipe {
        if let temperature = request.temperature {
            recipe.minTemperature = temperature
            recipe.maxTemperature = temperature
        }
        if let grindSetting = request.grindSetting?.roundTo(places: 1) {
            recipe.minGrindSetting = grindSetting
            recipe.maxGrindSetting = grindSetting
        }
        if let extractionTime = request.extractionTime {
            recipe.minExtractionTime = extractionTime
            recipe.maxExtractionTime = extractionTime
        }
        if let amountBeans = request.amountBeans?.roundTo(places: 1) {
            recipe.minAmountBeans = amountBeans
            recipe.maxAmountBeans = amountBeans
        }
        if let output = request.output?.roundTo(places: 1) {
            recipe.minOutput = output
            recipe.maxOutput = output
        }
        return try repository.update(recipe)
    }
}
