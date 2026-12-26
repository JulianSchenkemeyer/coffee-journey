//
//  CalibrateRecipe.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//
import Foundation


@MainActor struct CalibrateRecipe {
    let repository: RecipeRepository
    
    @discardableResult
    func callAsFunction(request: CalibrateRecipeRequest) throws -> Recipe {
        let recipe = request.recipe
        
        recipe.maxTemperature = request.temperature
        recipe.minTemperature = request.temperature
        
        recipe.maxExtractionTime = request.extractionTime
        recipe.minExtractionTime = request.extractionTime
        
        recipe.maxAmountBeans = request.amountBeans.roundTo(places: 1)
        recipe.minAmountBeans = request.amountBeans.roundTo(places: 1)
        
        recipe.maxGrindSetting = request.grindSetting.roundTo(places: 1)
        recipe.minGrindSetting = request.grindSetting.roundTo(places: 1)
        
        recipe.maxOutput = request.output.roundTo(places: 1)
        recipe.minOutput = request.output.roundTo(places: 1)
        
        return try repository.update(recipe)
    }
}
