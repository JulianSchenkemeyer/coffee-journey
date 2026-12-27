import CoffeeCore
import Foundation
#if DEBUG
// `previewCoffee` sets a property that only `CoffeeCore` can change. Release builds don't support this import.
@testable import CoffeeCore
#endif

// MARK: - Coffee Preview Mocks
// These mocks are intended for SwiftUI previews and tests.


extension Coffee {
    @MainActor
    public struct Mock {
        public static let espresso = Coffee(
            name: "Ethiopia Yirgacheffe",
            roaster: "Blue Bottle",
            roastCategory: "light",
            amount: 250,
            amountLeft: 250,
            lastRefill: Calendar.current.date(byAdding: .day, value: -3, to: .now) ?? .now,
            brews: [],
            recipes: [.init(temperature: 94, grindSetting: 10, extractionTime: 33, input: 18.4, output: 37.3, brewer: Equipment.Mock.picopresso, grinder: Equipment.Mock.c40),
                      .init(temperature: 94, grindSetting: 14, extractionTime: 20, input: 18.3, output: 36.5, brewer: Equipment.Mock.leverMachine, grinder: Equipment.Mock.c40)],
            totalBrews: 5,
            brewsSinceRefill: 1,
            roastDate: Calendar.current.date(byAdding: .day, value: -17, to: .now) ?? .now,
            rating: 4.5,
            notes: "Floral, citrus, tea-like body"
        )
        
        public static let filter = Coffee(
            name: "Colombia Huila",
            roaster: "Square Mile",
            roastCategory: "medium",
            amount: 250,
            amountLeft: 0, //75.5,
            lastRefill: Calendar.current.date(byAdding: .day, value: -3, to: .now) ?? .now,
            brews: [],
            recipes: [],
            totalBrews: 15,
            brewsSinceRefill: 3,
            roastDate: Calendar.current.date(byAdding: .day, value: -14, to: .now) ?? .now,
            rating: 4.0,
            notes: "Caramel, red apple, balanced"
        )
        
        public static let darkRoast = Coffee(
            name: "Sumatra Mandheling",
            roaster: "Local Roasters",
            roastCategory: "dark",
            amount: 250,
            amountLeft: 0,
            lastRefill: Calendar.current.date(byAdding: .day, value: -3, to: .now) ?? .now,
            brews: [],
            recipes: [],
            totalBrews: 54,
            brewsSinceRefill: 0,
            roastDate: Calendar.current.date(byAdding: .day, value: -3, to: .now) ?? .now,
            rating: 3.5,
            notes: "Chocolate, spice, low acidity"
        )
    }
}

extension Coffee {
    // A coffee with `recipeCount` recipes on distinct grinders, used on consecutive days.
    @MainActor public static func previewCoffee(recipeCount: Int) -> Coffee {
        let brewer = Equipment(name: "Picopresso", brand: "Wacaco", type: EquipmentType.machine.rawValue, notes: "")
        let recipes = (0..<recipeCount).map { index in
            let grinder = Equipment(name: "Grinder \(index + 1)", brand: "Generic", type: EquipmentType.grinder.rawValue, notes: "")
            let recipe = Recipe(temperature: 94, grindSetting: 10 + Double(index), extractionTime: 30, input: 18, output: 36, brewer: brewer, grinder: grinder)
#if DEBUG
            recipe.lastUsed = DateHelper.daysAgo(index, hour: 8, minute: 0)
#endif
            return recipe
        }
        return Coffee(
            name: "Preview Coffee",
            roaster: "Preview Roaster",
            roastCategory: RoastCategory.medium.rawValue,
            amount: 250,
            amountLeft: 180,
            lastRefill: .now,
            brews: [],
            recipes: recipes,
            totalBrews: 0,
            brewsSinceRefill: 0,
            roastDate: .now,
            rating: 0,
            notes: ""
        )
    }
}
