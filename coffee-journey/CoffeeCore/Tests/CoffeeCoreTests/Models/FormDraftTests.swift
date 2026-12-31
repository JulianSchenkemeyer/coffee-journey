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

    @Test func `a recipe draft is a duplicate only with both devices selected`() {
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

    @Test func `an equipment draft without grinder options starts with the defaults`() {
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

    @Test func aBrewDraftWithoutARecipeStartsWithTheDefaults() {
        let draft = BrewDraft()

        #expect(draft.recipe == nil)
        #expect(draft.amountCoffee == RecipeConstants.Beans.defaultValue)
        #expect(draft.grindSetting == RecipeConstants.GrindSetting.defaultValue)
        #expect(draft.temperature == RecipeConstants.Temperature.defaultValue)
        #expect(draft.extractionTime == RecipeConstants.ExtractionTime.defaultValue)
        #expect(draft.output == RecipeConstants.Output.defaultValue)
        #expect(draft.taste == RecipeConstants.Taste.defaultValue)
        #expect(draft.clarity == RecipeConstants.Clarity.defaultValue)
    }

    @Test func aBrewDraftStartsWithTheValuesOfTheRecipe() {
        let recipe = Recipe(temperature: 94, grindSetting: 10, extractionTime: 25, input: 18.4, output: 40.2)
        context.insert(recipe)
        let draft = BrewDraft(recipe: recipe)

        #expect(draft.recipe == recipe)
        #expect(draft.amountCoffee == 18.4)
        #expect(draft.grindSetting == 10)
        #expect(draft.temperature == 94)
        #expect(draft.extractionTime == 25)
        #expect(draft.output == 40.2)
        #expect(draft.taste == RecipeConstants.Taste.defaultValue)
        #expect(draft.clarity == RecipeConstants.Clarity.defaultValue)
    }

    @Test func aBrewDraftTakesOverTheParametersOfAnotherRecipe() {
        let stepless = Equipment(name: "Lagom", brand: "", type: EquipmentType.grinder.rawValue, notes: "",
                                 grinderOptions: GrinderOptions(isStepless: true, startingPoint: 9))
        context.insert(stepless)
        let first = Recipe(temperature: 94, grindSetting: 10, extractionTime: 25, input: 18.4, output: 40.2)
        let second = Recipe(temperature: 91, grindSetting: 7.3, extractionTime: 32, input: 16.5, output: 33.1,
                            grinder: stepless)
        context.insert(first)
        context.insert(second)
        var draft = BrewDraft(recipe: first)
        draft.amountCoffee = 20
        draft.taste = 5
        draft.clarity = 1

        draft.recipe = second
        draft.takeOverRecipeValues()

        #expect(draft.amountCoffee == 16.5)
        #expect(draft.grindSetting == 7.3)
        #expect(draft.temperature == 91)
        #expect(draft.extractionTime == 32)
        #expect(draft.output == 33.1)
        #expect(draft.taste == 5)
        #expect(draft.clarity == 1)
    }

    @Test func aBrewDraftNeedsARecipe() {
        let coffee = makeCoffee()
        var draft = BrewDraft()
        #expect(!draft.isComplete)
        #expect(draft.request(for: coffee, rating: .thumbsUp) == nil)

        // Without a recipe there is nothing to take over, so entered values stay.
        draft.output = 50
        draft.takeOverRecipeValues()
        #expect(draft.output == 50)

        let recipe = Recipe(temperature: 94, grindSetting: 10, extractionTime: 25, input: 18.4, output: 40.2)
        context.insert(recipe)
        draft.recipe = recipe
        #expect(draft.isComplete)
    }

    @Test func aBrewDraftCreatesARequestWithItsValues() throws {
        let coffee = makeCoffee()
        let recipe = Recipe(temperature: 94, grindSetting: 10, extractionTime: 25, input: 18.4, output: 40.2)
        context.insert(recipe)
        var draft = BrewDraft(recipe: recipe)
        draft.amountCoffee = 18.6
        draft.grindSetting = 11
        draft.temperature = 95
        draft.extractionTime = 28
        draft.output = 41.5
        draft.taste = 4
        draft.clarity = 2

        let request = try #require(draft.request(for: coffee, rating: .thumbsDown))

        #expect(request.coffee == coffee)
        #expect(request.recipe == recipe)
        #expect(request.amountCoffee == 18.6)
        #expect(request.grindSetting == 11)
        #expect(request.temperature == 95)
        #expect(request.extractionTime == 28)
        #expect(request.output == 41.5)
        #expect(request.taste == 4)
        #expect(request.clarity == 2)
        #expect(request.rating == .thumbsDown)
    }
}
