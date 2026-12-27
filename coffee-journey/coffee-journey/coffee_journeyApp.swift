//
//  coffee_journeyApp.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//

import CoffeeCore
import SwiftUI
import SwiftData
#if DEBUG
import CoffeeSampleData
#endif

@main
struct coffee_journeyApp: App {
    @State private var store: Result<OpenStore, any Error>
    
    init() {
        store = Self.openStore()
    }
    
    var body: some Scene {
        WindowGroup {
            switch store {
            case .success(let store):
                ContentView()
                    .environment(\.modelContext, store.context)
                    .environment(\.coffeeUseCases, store.useCases.coffee)
                    .environment(\.recipeUseCases, store.useCases.recipe)
                    .environment(\.equipmentUseCases, store.useCases.equipment)
                    .environment(\.brewUseCases, store.useCases.brew)
                    .environment(\.sheetCoordinator, store.sheetCoordinator)
                    .environment(\.sweetSpotTracker, store.sweetSpotTracker)
            case .failure(let error):
                StoreRecoveryView(
                    error: error,
                    files: StoreBackup(storeURL: ContainerFactory.defaultConfiguration.url).existingFiles,
                    retry: {
                        store = Self.openStore()
                        if case .success = store { return true }
                        return false
                    }
                )
            }
        }
    }
    
    private static func openStore() -> Result<OpenStore, any Error> {
        Result { OpenStore(container: try ContainerFactory.openDefault()) }
    }
}

/// Everything the views need once the store is open. Created once per launch, or again
/// when a retry on the recovery screen succeeds.
@MainActor
private struct OpenStore {
    let context: ModelContext
    let useCases: (coffee: CoffeeUseCases, recipe: RecipeUseCases, equipment: EquipmentUseCases, brew: BrewUseCases)
    let sheetCoordinator = SheetCoordinator()
    let sweetSpotTracker = SweetSpotTracker()
    
    init(container: ModelContainer) {
        context = ModelContext(container)

#if DEBUG
        SampleDataSeeder.seedIfRequested(context)
#endif

        useCases = UseCaseFactory.makeAll(context: context)
    }
}
