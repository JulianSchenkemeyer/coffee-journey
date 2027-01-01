//
//  coffee_journeyApp.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//

import CoffeeCore
import SwiftUI
import SwiftData
import CoffeeSampleData

@main
struct coffee_journeyApp: App {
    @State private var store: Result<OpenStore, StoreOpeningError>
    
    init() {
        store = Self.openStore()
    }
    
    var body: some Scene {
        WindowGroup {
            switch store {
            case .success(let store):
                ContentView()
                    .environment(\.modelContext, store.context)
                    .useCases(store.useCases)
                    .environment(\.sheetCoordinator, store.sheetCoordinator)
                    .environment(\.sweetSpotTracker, store.sweetSpotTracker)
            case .failure(let error):
                StoreRecoveryView(
                    error: error,
                    files: ContainerFactory.storeFiles,
                    retry: {
                        store = Self.openStore()
                        if case .success = store { return true }
                        return false
                    }
                )
            }
        }
    }
    
    private static func openStore() -> Result<OpenStore, StoreOpeningError> {
        Result { () throws(StoreOpeningError) in
            OpenStore(container: try ContainerFactory.openDefault())
        }
    }
}

/// Everything the views need once the store is open. Created once per launch, or again
/// when a retry on the recovery screen succeeds.
@MainActor
private struct OpenStore {
    let context: ModelContext
    let useCases: UseCases
    let sheetCoordinator = SheetCoordinator()
    let sweetSpotTracker = SweetSpotTracker()
    private let widgetReloader: WidgetReloader
    
    init(container: ModelContainer) {
        context = ModelContext(container)

        SampleDataSeeder.seedIfRequested(context)

        useCases = UseCaseFactory.makeAll(context: context)
        widgetReloader = WidgetReloader(context: context)
    }
}
