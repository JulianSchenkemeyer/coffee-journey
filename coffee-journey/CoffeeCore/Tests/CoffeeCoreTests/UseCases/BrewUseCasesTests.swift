//
//  BrewUseCasesTests.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 11.03.26.
//
import Foundation
import Testing
import SwiftData
@testable import CoffeeCore


struct BrewDrinkTests {

    // MARK: - Helpers

    private func prepareEnvironment() throws -> (BrewDrink, ModelContext) {
        let container = ContainerFactory.createInMemory()
        let context = ModelContext(container)
        let persistenceContext = SwiftDataPersistenceContext(modelContext: context)
        let transaction = SwiftDataPersistenceTransaction(persistenceContext: persistenceContext)
        let coffeeRepo = SwiftDataCoffeeRepository(persistenceContext: persistenceContext)
        let recipeRepo = SwiftDataRecipeRepository(persistenceContext: persistenceContext)
        let equipmentRepo = SwiftDataEquipmentRepository(persistenceContext: persistenceContext)
        let useCase = BrewDrink(
            recordBrew: RecordBrew(coffeeRepository: coffeeRepo),
            updateRecipeFromBrew: UpdateRecipeFromBrew(recipeRepository: recipeRepo),
            incrementEquipmentUses: IncrementEquipmentUses(equipmentRepository: equipmentRepo),
            transaction: transaction
        )
        return (useCase, context)
    }

    private func makeCoffee(amountLeft: Double = 250.0, into context: ModelContext) -> Coffee {
        let coffee = Coffee(
            name: "Ethiopia",
            roaster: "Blue Bottle",
            roastCategory: "Light",
            amount: amountLeft,
            amountLeft: amountLeft,
            lastRefill: .now,
            brews: [],
            recipes: [],
            totalBrews: 0,
            brewsSinceRefill: 0,
            roastDate: .now,
            rating: 0.0,
            notes: ""
        )
        context.insert(coffee)
        return coffee
    }
    
    private func makeEquipment(type: EquipmentType,into context: ModelContext) -> Equipment {
        let equipment = Equipment(name: "Generic", brand: "Generic", type: type.rawValue, notes: "")
        context.insert(equipment)
        return equipment
    }

    private func makeRecipe(brewer: Equipment, grinder: Equipment, into context: ModelContext) -> Recipe {
        let recipe = Recipe(
            minTemperature: 90,
            maxTemperature: 96,
            minGrindSetting: 8.0,
            maxGrindSetting: 10.0,
            minExtractionTime: 25,
            maxExtractionTime: 35,
            minBeans: 17.0,
            maxBeans: 19.0,
            minOutput: 30.0,
            maxOutput: 36.0,
            brewer: brewer,
            grinder: grinder
        )
        context.insert(recipe)
        return recipe
    }

    private func makeRequest(
        coffee: Coffee,
        recipe: Recipe,
        amountCoffee: Double = 18.0,
        grindSetting: Double = 9.0,
        temperature: Int = 93,
        extractionTime: Int = 30,
        output: Double = 33.0,
        taste: BrewTaste = .balanced,
        rating: BrewRating = .thumbsUp
    ) -> BrewRequest {
        BrewRequest(
            coffee: coffee,
            recipe: recipe,
            amountCoffee: amountCoffee,
            grindSetting: grindSetting,
            temperature: temperature,
            extractionTime: extractionTime,
            output: output,
            taste: taste.rawValue,
            clarity: BrewClarity.clean.rawValue,
            rating: rating
        )
    }

    // MARK: - Rollback

    private struct BrewTestError: Error {}

    // The in-memory store cannot fail on demand. This fails in the last step of a brew,
    // after the recipe, the equipment and the coffee have been changed.
    private struct FailingCoffeeRepository: CoffeeRepository {
        func create(_ coffee: Coffee) throws -> Coffee { throw BrewTestError() }
        func update(_ coffee: Coffee) throws -> Coffee { throw BrewTestError() }
        func delete(_ coffee: Coffee) throws { throw BrewTestError() }
        func exists(name: String, roaster: String, excluding: Coffee?) throws -> Bool { throw BrewTestError() }
    }

    @Test func failedBrewChangesNothing() async throws {
        let (working, context) = try prepareEnvironment()
        let useCase = BrewDrink(
            recordBrew: RecordBrew(coffeeRepository: FailingCoffeeRepository()),
            updateRecipeFromBrew: working.updateRecipeFromBrew,
            incrementEquipmentUses: working.incrementEquipmentUses,
            transaction: working.transaction
        )
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        try context.save()

        // 20 g lies outside the recipe's range, so the brew would also widen it.
        await #expect(throws: BrewTestError.self) {
            try await useCase(request: makeRequest(coffee: coffee, recipe: recipe, amountCoffee: 20))
        }
        // A later save must not store anything left over from the failed brew.
        try context.save()

        let stored = ModelContext(context.container)
        #expect(try stored.fetchCount(FetchDescriptor<Brew>()) == 0)

        let storedCoffee = try #require(try stored.fetch(FetchDescriptor<Coffee>()).first)
        #expect(storedCoffee.totalBrews == 0)
        #expect(storedCoffee.brewsSinceRefill == 0)
        #expect(storedCoffee.amountLeft == 250)

        let storedRecipe = try #require(try stored.fetch(FetchDescriptor<Recipe>()).first)
        #expect(storedRecipe.maxAmountBeans == 19)
        #expect(storedRecipe.lastUsed == nil)

        let equipment = try stored.fetch(FetchDescriptor<Equipment>())
        #expect(equipment.count == 2)
        #expect(equipment.allSatisfy { $0.totalUses == 0 && $0.usesSinceLastMaintenance == 0 })
    }

    // MARK: - Stored brew

    @Test func theValuesOfTheDraftReachTheStoredBrew() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let roastDate = try #require(Calendar.current.date(byAdding: .day, value: -12, to: .now))
        coffee.newestRefill?.roastDate = roastDate
        let recipe = Recipe(temperature: 93, grindSetting: 9, extractionTime: 30, input: 18, output: 33)
        context.insert(recipe)
        var draft = BrewDraft(recipe: recipe)
        // Values as steppers leave them.
        draft.amountCoffee = 18.60000000000001
        draft.grindSetting = 7.299999999999999
        draft.temperature = 95
        draft.extractionTime = 28
        draft.output = 41.50000000000001
        draft.taste = 4
        draft.clarity = 2
        let request = try #require(draft.request(for: coffee, rating: .thumbsDown))

        let start = Date.now
        try await useCase(request: request)
        let end = Date.now

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let brews = try ModelContext(context.container).fetch(FetchDescriptor<Brew>())
        let brew = try #require(brews.first)
        #expect(brews.count == 1)
        #expect((start...end).contains(brew.date))
        #expect(brew.beanAge == 12)
        #expect(brew.amountCoffee == 18.6)
        #expect(brew.grindSetting == 7.3)
        #expect(brew.temperature == 95)
        #expect(brew.extractionTime == 28)
        #expect(brew.output == 41.5)
        #expect(brew.taste == 4)
        #expect(brew.clarity == 2)
        #expect(brew.rating == .thumbsDown)
        #expect(brew.coffee?.persistentModelID == coffee.persistentModelID)
        #expect(brew.recipe?.persistentModelID == recipe.persistentModelID)
    }

    // MARK: - Coffee counters

    @Test func brewIncrementsTotalBrews() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe)

        try await useCase(request: request)

        #expect(coffee.totalBrews == 1)
        
        try await useCase(request: request)

        #expect(coffee.totalBrews == 2)
    }

    @Test func brewIncrementBrewsSinceRefill() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe)

        try await useCase(request: request)

        #expect(coffee.brewsSinceRefill == 1)
    }
    
    @Test func brewIncrementsTotalEquimentUses() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe)

        try await useCase(request: request)

        #expect(recipe.grinder?.totalUses == 1)
        #expect(recipe.brewer?.totalUses == 1)
        #expect(recipe.grinder?.usesSinceLastMaintenance == 1)
        #expect(recipe.brewer?.usesSinceLastMaintenance == 1)
        
        try await useCase(request: request)

        #expect(recipe.grinder?.totalUses == 2)
        #expect(recipe.brewer?.totalUses == 2)
        #expect(recipe.grinder?.usesSinceLastMaintenance == 2)
        #expect(recipe.brewer?.usesSinceLastMaintenance == 2)
    }

    @Test func `a brew increments the equipment uses since the last maintenance`() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe)

        try await useCase(request: request)

        #expect(grinder.usesSinceLastMaintenance == 1)
        #expect(brewer.usesSinceLastMaintenance == 1)
    }

    @Test func brewDeductsAmountFromCoffee() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(amountLeft: 250.0, into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe, amountCoffee: 18.0)

        try await useCase(request: request)

        #expect(coffee.amountLeft == 232.0)
    }

    @Test func brewDoesNotReduceAmountLeftBelowZero() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(amountLeft: 10.0, into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe, amountCoffee: 18.0)

        try await useCase(request: request)

        #expect(coffee.amountLeft == 0.0)
    }

    @Test func brewAppendsToCoffeeBrewList() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe)

        try await useCase(request: request)

        #expect(coffee.brews.count == 1)
    }

    // MARK: - Recipe calibration (thumbsUp)

    @Test func thumbsUpUpdatesRecipeLastUsed() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe, rating: .thumbsUp)

        try await useCase(request: request)

        #expect(recipe.lastUsed != nil)
    }

    @Test func `a thumbs-up brew within the ranges doesn't change them`() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        // Recipe has a wide range; brew falls within it — ranges should not change
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)   // beans: 17–19, grind: 8–10, temp: 90–96, time: 25–35, output: 30–36
        let request = makeRequest(coffee: coffee, recipe: recipe, rating: .thumbsUp)   // beans: 18, grind: 9, temp: 93, time: 30, output: 33

        try await useCase(request: request)

        #expect(recipe.minAmountBeans == 17.0)
        #expect(recipe.maxAmountBeans == 19.0)
        #expect(recipe.minGrindSetting == 8.0)
        #expect(recipe.maxGrindSetting == 10.0)
    }

    @Test func thumbsUpExpandsRecipeRangeWhenBrewIsOutsideBounds() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        _ = makeEquipment(type: .grinder, into: context)
        _ = makeEquipment(type: .machine, into: context)
        // Recipe with exact single-value ranges
        let recipe = Recipe(
            temperature: 93,
            grindSetting: 9.0,
            extractionTime: 30,
            input: 18.0,
            output: 33.0
        )
        context.insert(recipe)
        // Brew with values outside the locked range
        let request = makeRequest(
            coffee: coffee,
            recipe: recipe,
            amountCoffee: 20.0,
            grindSetting: 11.0,
            temperature: 95,
            extractionTime: 35,
            output: 38.0,
            taste: .balanced,
            rating: .thumbsUp
        )

        try await useCase(request: request)

        #expect(recipe.maxAmountBeans == 20.0)
        #expect(recipe.maxGrindSetting == 11.0)
        #expect(recipe.maxTemperature == 95)
        #expect(recipe.maxExtractionTime == 35)
        #expect(recipe.maxOutput == 38.0)
    }

    // MARK: - Range expansion

    @Test func thumbsUpReportsExpandedParameters() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)   // grind: 8–10, temp: 90–96
        let request = makeRequest(
            coffee: coffee,
            recipe: recipe,
            amountCoffee: 18.0,
            grindSetting: 7.0,
            temperature: 93,
            extractionTime: 30,
            output: 38.0,
            taste: .balanced,
            rating: .thumbsUp
        )

        let expansion = try await useCase(request: request)

        #expect(expansion.parameters == [.grindSetting, .output])
        #expect(expansion.sweetSpotParameters == [.grindSetting])
        #expect(expansion.isNewSweetSpot)
        #expect(recipe.minGrindSetting == 7.0)
        #expect(recipe.maxOutput == 38.0)
    }

    @Test func thumbsUpInsideRangesReportsNoExpansion() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe, rating: .thumbsUp)

        let expansion = try await useCase(request: request)

        #expect(expansion == .none)
        #expect(!expansion.isNewSweetSpot)
    }

    @Test func expandingOnlyMeasuredResultsIsNotANewSweetSpot() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)   // time: 25–35, output: 30–36
        let request = makeRequest(
            coffee: coffee,
            recipe: recipe,
            amountCoffee: 18.0,
            grindSetting: 9.0,
            temperature: 93,
            extractionTime: 40,
            output: 29.0,
            taste: .balanced,
            rating: .thumbsUp
        )

        let expansion = try await useCase(request: request)

        #expect(expansion.parameters == [.extractionTime, .output])
        #expect(!expansion.isNewSweetSpot)
    }

    @Test func thumbsDownNeverReportsExpansion() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(
            coffee: coffee,
            recipe: recipe,
            amountCoffee: 20.0,
            grindSetting: 11.0,
            temperature: 99,
            extractionTime: 40,
            output: 40.0,
            taste: .bitter,
            rating: .thumbsDown
        )

        let expansion = try await useCase(request: request)

        #expect(expansion == .none)
    }

    // MARK: - Rounding

    @Test func `brewing the suggested values is not a new sweet spot, despite rounding errors`() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        // Limits as stored before values were rounded
        let recipe = Recipe(temperature: 93, grindSetting: 9.0, extractionTime: 30, input: 18.500000000000007, output: 33.00000000000001)
        context.insert(recipe)
        let request = makeRequest(
            coffee: coffee,
            recipe: recipe,
            amountCoffee: recipe.amountBeans,
            grindSetting: recipe.grindSetting,
            temperature: recipe.temperature,
            extractionTime: recipe.extractionTime,
            output: recipe.output,
            taste: .balanced,
            rating: .thumbsUp
        )

        let expansion = try await useCase(request: request)

        #expect(expansion == .none)
        #expect(recipe.minAmountBeans == 18.5)
        #expect(recipe.maxAmountBeans == 18.5)
    }

    @Test func brewStoresValuesRoundedToOneDecimal() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let recipe = Recipe(temperature: 93, grindSetting: 9.0, extractionTime: 30, input: 18.5, output: 33.0)
        context.insert(recipe)
        let request = makeRequest(coffee: coffee, recipe: recipe, amountCoffee: 18.500000000000007)

        let expansion = try await useCase(request: request)

        #expect(coffee.brews.map(\.amountCoffee) == [18.5])
        #expect(expansion == .none)
    }

    // MARK: - Missing clarity

    @Test func brewWithoutClarityHasNoClarityDescription() {
        let brew = Brew(date: .now, beanAge: 14, amountCoffee: 18, grindSetting: 9, temperature: 93, extractionTime: 30,
                        taste: BrewTaste.balanced.rawValue, output: 33, rating: .thumbsUp)

        #expect(brew.clarityDescription == nil)
    }

    // MARK: - Recipe calibration (thumbsDown)

    @Test func thumbsDownUpdatesRecipeLastUsed() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe, rating: .thumbsDown)

        try await useCase(request: request)

        #expect(recipe.lastUsed != nil)
    }

    @Test func thumbsDownDoesNotChangeRecipeRanges() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(
            coffee: coffee,
            recipe: recipe,
            amountCoffee: 20.0,
            grindSetting: 11.0,
            temperature: 99,
            extractionTime: 40,
            output: 40.0,
            taste: .bitter,
            rating: .thumbsDown
        )

        try await useCase(request: request)

        #expect(recipe.minAmountBeans == 17.0)
        #expect(recipe.maxAmountBeans == 19.0)
        #expect(recipe.minGrindSetting == 8.0)
        #expect(recipe.maxGrindSetting == 10.0)
        #expect(recipe.minTemperature == 90)
        #expect(recipe.maxTemperature == 96)
        #expect(recipe.minExtractionTime == 25)
        #expect(recipe.maxExtractionTime == 35)
        #expect(recipe.minOutput == 30.0)
        #expect(recipe.maxOutput == 36.0)
    }

    @Test func thumbsDownStillAppendsBrew() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(into: context)
        let grinder = makeEquipment(type: .grinder, into: context)
        let brewer = makeEquipment(type: .machine, into: context)
        let recipe = makeRecipe(brewer: brewer, grinder: grinder, into: context)
        let request = makeRequest(coffee: coffee, recipe: recipe, rating: .thumbsDown)

        try await useCase(request: request)

        #expect(coffee.brews.count == 1)
        #expect(coffee.totalBrews == 1)
    }

    // MARK: - Used-up coffee

    @Test func usingUpTheBeansLeavesExactlyZero() async throws {
        let (useCase, context) = try prepareEnvironment()
        let coffee = makeCoffee(amountLeft: 250, into: context)
        let recipe = Recipe(temperature: 93, grindSetting: 9.0, extractionTime: 30, input: 18.2, output: 33.0)
        context.insert(recipe)

        for amount in Array(repeating: 18.2, count: 13) + [13.4] {
            try await useCase(request: makeRequest(coffee: coffee, recipe: recipe, amountCoffee: amount))
        }

        #expect(coffee.amountLeft == 0)
    }
}
