//
//  UseCaseEnvironment.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI


// The use cases that views read from the environment. The defaults crash when they are used.
extension EnvironmentValues {
    @Entry var coffeeUseCases = UseCases.notInjected.coffee
    @Entry var recipeUseCases = UseCases.notInjected.recipe
    @Entry var equipmentUseCases = UseCases.notInjected.equipment
    @Entry var brewUseCases = UseCases.notInjected.brew
}

extension View {
    /// Injects the use cases of all areas.
    func useCases(_ useCases: UseCases) -> some View {
        environment(\.coffeeUseCases, useCases.coffee)
            .environment(\.recipeUseCases, useCases.recipe)
            .environment(\.equipmentUseCases, useCases.equipment)
            .environment(\.brewUseCases, useCases.brew)
    }
}
