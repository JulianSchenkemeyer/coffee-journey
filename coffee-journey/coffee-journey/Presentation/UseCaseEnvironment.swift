//
//  UseCaseEnvironment.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI


// The use cases that views read from the environment. The defaults crash, so a missing
// injection is noticed immediately.
extension EnvironmentValues {
    @Entry var coffeeUseCases: CoffeeUseCases = {
        return CoffeeUseCases(
            create: { _ in
                fatalError("CoffeeUseCases not injected")
            },
            update: { _, _ in
                fatalError("CoffeeUseCases not injected")
            },
            delete: { _ in
                fatalError("CoffeeUseCases not injected")
            },
            checkExists: { _, _, _ in
                fatalError("CoffeeUseCases not injected")
            },
            refill: { _, _, _ in
                fatalError("CoffeeUseCases not injected")
            },
            empty: { _ in
                fatalError("CoffeeUseCases not injected")
            }
        )
    }()

    @Entry var recipeUseCases: RecipeUseCases = {
        return RecipeUseCases(
            create: { _ in
                fatalError("RecipeUseCases not injected")
            },
            update: { _, _ in
                fatalError("RecipeUseCases not injected")
            },
            delete: { _ in
                fatalError("RecipeUseCases not injected")
            },
            calibrate: { _ in
                fatalError("RecipeUseCases not injected")
            }
        )
    }()

    @Entry var equipmentUseCases: EquipmentUseCases = {
        return EquipmentUseCases(
            create: { _ in
                fatalError("EquipmentUseCases not injected")
            },
            update: { _, _ in
                fatalError("EquipmentUseCases not injected")
            },
            delete: { _ in
                fatalError("EquipmentUseCases not injected")
            },
            performMaintenance: { _, _, _ in
                fatalError("EquipmentUseCases not injected")
            },
            updateMaintenanceTemplate: { _, _ in
                fatalError("EquipmentUseCases not injected")
            }
        )
    }()

    @Entry var brewUseCases: BrewUseCases = {
        return BrewUseCases(
            delete: { _ in
                fatalError("BrewUseCases not injected")
            },
            brew: { _, _, _ in
                fatalError("BrewUseCases not injected")
            }
        )
    }()
}
