//
//  coffee_journeyApp.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//

import SwiftUI
import SwiftData

@main
struct coffee_journeyApp: App {
    let container: ModelContainer
    let context: ModelContext
    let sheetManager = SheetCoordinator()
    let sweetSpotTracker = SweetSpotTracker()
    
    let coffeeUseCases: CoffeeUseCases
    let recipeUseCases: RecipeUseCases
    let equipmentUseCases: EquipmentUseCases
    let brewUseCases: BrewUseCases
    
    init() {
        self.container = ContainerFactory.createDefault()
        self.context = ModelContext(container)

#if DEBUG
        SampleDataSeeder.seedIfRequested(context)
#endif

        // Create all use cases once during initialization
        let useCases = UseCaseFactory.makeAll(context: context)
        self.coffeeUseCases = useCases.coffee
        self.recipeUseCases = useCases.recipe
        self.equipmentUseCases = useCases.equipment
        self.brewUseCases = useCases.brew
    }
    
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .environment(\.modelContext, context)
        .environment(\.coffeeUseCases, coffeeUseCases)
        .environment(\.recipeUseCases, recipeUseCases)
        .environment(\.equipmentUseCases, equipmentUseCases)
        .environment(\.brewUseCases, brewUseCases)
        .environment(\.sheetCoordinator, sheetManager)
        .environment(\.sweetSpotTracker, sweetSpotTracker)
    }
}
