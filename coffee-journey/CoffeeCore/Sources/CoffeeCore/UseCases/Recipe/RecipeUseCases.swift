//
//  RecipeUseCases.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//

import Foundation
import SwiftData


public struct RecipeUseCases {
    public var create: @MainActor (CreateRecipeRequest) throws -> Recipe
    public var update: @MainActor (Recipe, UpdateRecipeRequest) throws -> Recipe
    public var delete: @MainActor (Recipe) throws -> Void
    public var calibrate: @MainActor (CalibrateRecipeRequest) throws -> Recipe
}

enum RecipeUseCaseFactory {
    
    @MainActor
    static func make(repository: any RecipeRepository) -> RecipeUseCases {
        let create = CreateRecipe(repository: repository).callAsFunction
        let update = UpdateRecipe(repository: repository).callAsFunction
        let delete = DeleteRecipe(repository: repository).callAsFunction
        let calibrate = CalibrateRecipe(repository: repository).callAsFunction
        
        return RecipeUseCases(
            create: create,
            update: update,
            delete: delete,
            calibrate: calibrate
        )
    }
}
