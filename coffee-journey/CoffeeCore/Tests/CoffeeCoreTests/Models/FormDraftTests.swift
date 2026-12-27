//
//  FormDraftTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import CoffeeCore


struct FormDraftTests {
    private let context = ModelContext(ContainerFactory.createInMemory())

    private func makeEquipment(_ name: String, type: EquipmentType) -> Equipment {
        let equipment = Equipment(name: name, brand: "", type: type.rawValue, notes: "")
        context.insert(equipment)
        return equipment
    }

    private func makeCoffee() -> Coffee {
        let coffee = Coffee(
            name: "Kenya", roaster: "Onyx", roastCategory: RoastCategory.dark.rawValue, amount: 250, amountLeft: 250,
            lastRefill: .now, brews: [], recipes: [], totalBrews: 0, brewsSinceRefill: 0, roastDate: .now,
            rating: 4.5, notes: "Berries"
        )
        context.insert(coffee)
        return coffee
    }

    @Test func aRecipeDraftNeedsABrewerAndAGrinder() {
        let coffee = makeCoffee()
        var draft = RecipeDraft()
        #expect(!draft.isComplete)

        draft.brewer = makeEquipment("Robot", type: .machine)
        #expect(!draft.isComplete)
        #expect(draft.createRequest(for: coffee) == nil)

        draft.grinder = makeEquipment("C40", type: .grinder)
        #expect(draft.isComplete)
        #expect(draft.createRequest(for: coffee)?.brewer.name == "Robot")
    }

    @Test func aRecipeDraftIsADuplicateOnlyWithBothDevicesSelected() {
        let coffee = makeCoffee()
        // Both devices of this recipe were deleted, so it must not match an empty selection.
        coffee.recipes.append(Recipe(temperature: 94, grindSetting: 10, extractionTime: 30, input: 18, output: 36))
        #expect(!RecipeDraft().isDuplicate(in: coffee))

        let brewer = makeEquipment("Robot", type: .machine)
        let grinder = makeEquipment("C40", type: .grinder)
        coffee.recipes.append(Recipe(temperature: 94, grindSetting: 10, extractionTime: 30, input: 18, output: 36,
                                     brewer: brewer, grinder: grinder))

        #expect(!RecipeDraft(brewer: brewer).isDuplicate(in: coffee))
        #expect(RecipeDraft(brewer: brewer, grinder: grinder).isDuplicate(in: coffee))
    }

    @Test func anUntouchedRecipeDraftChangesNothing() {
        let recipe = Recipe(temperature: 94, grindSetting: 10, extractionTime: 30, input: 18.4, output: 36)
        context.insert(recipe)
        var draft = RecipeDraft(recipe: recipe)

        let untouched = draft.updateRequest(for: recipe)
        #expect(untouched.temperature == nil)
        #expect(untouched.grindSetting == nil)
        #expect(untouched.extractionTime == nil)
        #expect(untouched.amountBeans == nil)
        #expect(untouched.output == nil)

        draft.output = 40
        #expect(draft.updateRequest(for: recipe).output == 40)
    }

    @Test func aCoffeeDraftNeedsANameAndARoaster() {
        #expect(!CoffeeDraft().isComplete)
        #expect(!CoffeeDraft(name: "Kenya", roaster: " ").isComplete)
        #expect(CoffeeDraft(name: "Kenya", roaster: "Onyx").isComplete)
    }

    @Test func aCoffeeDraftStartsWithTheValuesOfTheCoffee() {
        let request = CoffeeDraft(coffee: makeCoffee()).updateRequest

        #expect(request.name == "Kenya")
        #expect(request.roaster == "Onyx")
        #expect(request.roastCategory == .dark)
        #expect(request.rating == 4.5)
        #expect(request.notes == "Berries")
    }

    @Test func anEquipmentDraftNeedsAName() {
        #expect(!EquipmentDraft().isComplete)
        #expect(!EquipmentDraft(name: " \n", brand: "Fellow").isComplete)
        #expect(EquipmentDraft(name: "Stagg EKG").isComplete)
    }

    @Test func anEquipmentDraftStartsWithTheValuesOfTheEquipment() {
        let grinder = Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: "Red Clix",
                                grinderOptions: GrinderOptions(isStepless: true, startingPoint: 7.5))
        context.insert(grinder)

        let request = EquipmentDraft(equipment: grinder).request

        #expect(request.name == "C40")
        #expect(request.brand == "Comandante")
        #expect(request.type == .grinder)
        #expect(request.notes == "Red Clix")
        #expect(request.grinderOptions?.isStepless == true)
        #expect(request.grinderOptions?.startingPoint == 7.5)
    }

    @Test func anEquipmentDraftWithoutGrinderOptionsStartsWithTheDefaults() {
        let grinder = Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: "",
                                grinderOptions: nil)
        context.insert(grinder)

        #expect(EquipmentDraft().type == .machine)
        for draft in [EquipmentDraft(), EquipmentDraft(equipment: grinder)] {
            #expect(!draft.isStepless)
            #expect(draft.startingPoint == RecipeConstants.GrindSetting.defaultValue)
        }
    }

    @Test func aSteppedEquipmentDraftHasAWholeStartingPoint() {
        var draft = EquipmentDraft(name: "C40", type: .grinder, isStepless: true, startingPoint: 7.4)

        draft.isStepless = false
        #expect(draft.startingPoint == 7)

        // Switching back doesn't bring the decimal back.
        draft.isStepless = true
        #expect(draft.startingPoint == 7)
    }
}
