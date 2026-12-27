//
//  PreviewUsecaseEnvironment.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 20.11.25.
//
import CoffeeCore
import SwiftUI
import SwiftData
#if DEBUG
import CoffeeSampleData
#endif

#if DEBUG

/// PreviewModifier that provides a seeded SwiftData container and all required environment dependencies.
/// 
/// Usage:
/// ```swift
/// #Preview(traits: .sampleData) {
///     @Previewable @Query var coffees: [Coffee]
///     return CoffeeShelfView()
/// }
/// ```
struct SampleDataModifier: PreviewModifier {
    
    static func makeSharedContext() throws -> ModelContainer {
        let container = ContainerFactory.createInMemory()
        let context = container.mainContext
        
        // Seed context with sample data
        try SampleDataFactoryV2.seedContext(context)
        
        return container
    }
    
    func body(content: Content, context: ModelContainer) -> some View {
        // The context the views read from, as in the app. A second one wouldn't see their models.
        let useCases = UseCaseFactory.makeAll(context: context.mainContext)
        
        content
            .modelContainer(context)
            .environment(\.coffeeUseCases, useCases.coffee)
            .environment(\.recipeUseCases, useCases.recipe)
            .environment(\.equipmentUseCases, useCases.equipment)
            .environment(\.brewUseCases, useCases.brew)
            .environment(\.sheetCoordinator, SheetCoordinator())
            .environment(\.router, Router())
    }
}

extension PreviewTrait where T == Preview.ViewTraits {
    static var sampleData: Self { .modifier(SampleDataModifier()) }
}

#endif
