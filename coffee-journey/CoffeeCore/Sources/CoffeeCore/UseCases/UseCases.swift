//
//  UseCases.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 25.10.25.
//

import Foundation
import SwiftData


/// The use cases of all areas. `UseCaseFactory` creates them.
public struct UseCases {
    public let coffee: CoffeeUseCases
    public let recipe: RecipeUseCases
    public let equipment: EquipmentUseCases
    public let brew: BrewUseCases
}

extension UseCases {
    /// Defaults for the environment of the app. Every action crashes, so a missing injection is
    /// noticed immediately.
    public static let notInjected = UseCases(
        coffee: CoffeeUseCases(
            create: { _ in fatalError("CoffeeUseCases not injected") },
            update: { _, _ in fatalError("CoffeeUseCases not injected") },
            delete: { _ in fatalError("CoffeeUseCases not injected") },
            checkExists: { _, _, _ in fatalError("CoffeeUseCases not injected") },
            refill: { _, _, _ in fatalError("CoffeeUseCases not injected") },
            empty: { _ in fatalError("CoffeeUseCases not injected") }
        ),
        recipe: RecipeUseCases(
            create: { _ in fatalError("RecipeUseCases not injected") },
            update: { _, _ in fatalError("RecipeUseCases not injected") },
            delete: { _ in fatalError("RecipeUseCases not injected") },
            calibrate: { _ in fatalError("RecipeUseCases not injected") }
        ),
        equipment: EquipmentUseCases(
            create: { _ in fatalError("EquipmentUseCases not injected") },
            update: { _, _ in fatalError("EquipmentUseCases not injected") },
            delete: { _ in fatalError("EquipmentUseCases not injected") },
            performMaintenance: { _, _, _ in fatalError("EquipmentUseCases not injected") },
            updateMaintenanceTemplate: { _, _ in fatalError("EquipmentUseCases not injected") }
        ),
        brew: BrewUseCases(
            delete: { _ in fatalError("BrewUseCases not injected") },
            brew: { _, _, _ in fatalError("BrewUseCases not injected") }
        )
    )
}

/// Factory for creating all domain-specific use case containers
public enum UseCaseFactory {
    
    @MainActor
    public static func makeAll(context: ModelContext) -> UseCases {
        let persistenceContext = SwiftDataPersistenceContext(modelContext: context)
        let transaction = SwiftDataPersistenceTransaction(persistenceContext: persistenceContext)

        let coffeeRepository = SwiftDataCoffeeRepository(persistenceContext: persistenceContext)
        let equipmentRepository = SwiftDataEquipmentRepository(persistenceContext: persistenceContext)
        let recipeRepository = SwiftDataRecipeRepository(persistenceContext: persistenceContext)
        let brewRepository = SwiftDataBrewRepository(persistenceContext: persistenceContext)

        let coffeeUseCases = CoffeeUseCaseFactory.make(repository: coffeeRepository)
        let recipeUseCases = RecipeUseCaseFactory.make(repository: recipeRepository)
        let equipmentUseCases = EquipmentUseCaseFactory.make(
            repository: equipmentRepository,
            transaction: transaction
        )
        let brewUseCases = BrewUseCaseFactory.make(
            brewRepository: brewRepository,
            coffeeRepository: coffeeRepository,
            recipeRepository: recipeRepository,
            equipmentRepository: equipmentRepository,
            transaction: transaction
        )
        
        return UseCases(
            coffee: coffeeUseCases,
            recipe: recipeUseCases,
            equipment: equipmentUseCases,
            brew: brewUseCases
        )
    }
}

