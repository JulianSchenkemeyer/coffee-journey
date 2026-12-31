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
            create: notInjected("CoffeeUseCases"),
            update: notInjected("CoffeeUseCases"),
            delete: notInjected("CoffeeUseCases"),
            checkExists: notInjected("CoffeeUseCases"),
            refill: notInjected("CoffeeUseCases"),
            empty: notInjected("CoffeeUseCases")
        ),
        recipe: RecipeUseCases(
            create: notInjected("RecipeUseCases"),
            update: notInjected("RecipeUseCases"),
            delete: notInjected("RecipeUseCases"),
            calibrate: notInjected("RecipeUseCases")
        ),
        equipment: EquipmentUseCases(
            create: notInjected("EquipmentUseCases"),
            update: notInjected("EquipmentUseCases"),
            delete: notInjected("EquipmentUseCases"),
            performMaintenance: notInjected("EquipmentUseCases"),
            updateMaintenanceTemplate: notInjected("EquipmentUseCases")
        ),
        brew: BrewUseCases(
            delete: notInjected("BrewUseCases"),
            brew: notInjected("BrewUseCases")
        )
    )

    /// An action that crashes when it is called, for any number of parameters.
    private static func notInjected<each Input, Output>(
        _ name: String, file: StaticString = #fileID, line: UInt = #line
    ) -> @MainActor (repeat each Input) -> Output {
        { (_: repeat each Input) in fatalError("\(name) not injected", file: file, line: line) }
    }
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

