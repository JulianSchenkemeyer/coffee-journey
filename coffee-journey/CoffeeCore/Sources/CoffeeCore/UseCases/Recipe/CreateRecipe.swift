//
//  CreateRecipe.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 01.02.26.
//
import Foundation
import SwiftData


@MainActor struct CreateRecipe {
    let repository: RecipeRepository
    
    @discardableResult
    func callAsFunction(request: CreateRecipeRequest) throws -> Recipe {
        guard request.brewer.type == .machine, request.grinder.type == .grinder else {
            throw RecipeError.wrongEquipmentType
        }

        guard !request.coffee.hasRecipe(brewer: request.brewer, grinder: request.grinder) else {
            throw RecipeError.duplicateEquipmentPair
        }

        let recipe = Recipe(
            temperature: request.temperature,
            grindSetting: request.grindSetting.roundTo(places: 1),
            extractionTime: request.extractionTime,
            input: request.amountBeans.roundTo(places: 1),
            output: request.output.roundTo(places: 1),
            brewer: request.brewer,
            grinder: request.grinder
        )
        
        recipe.coffee = request.coffee
        recipe.lastUsed = .now
        return try repository.create(recipe)
    }
}
