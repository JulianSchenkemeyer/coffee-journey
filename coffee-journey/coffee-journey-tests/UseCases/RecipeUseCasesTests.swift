//
//  RecipeUseCasesTests.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 11.03.26.
//
import Foundation
import Testing
import SwiftData
@testable import coffee_journey


@MainActor
struct RecipeUseCasesTests {

    // MARK: - Helpers

    private func prepareEnvironment() throws -> (SwiftDataRecipeRepository, ModelContext) {
        let container = ContainerFactory.createInMemory()
        let context = ModelContext(container)
        let persistenceContext = SwiftDataPersistenceContext(modelContext: context)
        let repository = SwiftDataRecipeRepository(persistenceContext: persistenceContext)
        return (repository, context)
    }

    private func makeCoffee(into context: ModelContext) -> Coffee {
        let coffee = Coffee(
            name: "Ethiopia",
            roaster: "Blue Bottle",
            roastCategory: RoastCategory.light.rawValue,
            amount: 250.0,
            amountLeft: 250.0,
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

    // A recipe with a wide range to give calibration tests room to work with
    private func makeWideRecipe(into context: ModelContext) -> Recipe {
        let recipe = Recipe(
            minTemperature: 88,
            maxTemperature: 98,
            minGrindSetting: 7.0,
            maxGrindSetting: 12.0,
            minExtractionTime: 22,
            maxExtractionTime: 38,
            minBeans: 16.0,
            maxBeans: 20.0,
            minOutput: 28.0,
            maxOutput: 40.0
        )
        context.insert(recipe)
        return recipe
    }

    private func makeEquipment(_ name: String, type: EquipmentType, into context: ModelContext) -> Equipment {
        let equipment = Equipment(name: name, brand: "Generic", type: type.rawValue, notes: "")
        context.insert(equipment)
        return equipment
    }

    private func makeCreateRequest(
        coffee: Coffee,
        brewer: Equipment,
        grinder: Equipment
    ) -> CreateRecipeRequest {
        CreateRecipeRequest(
            grinder: grinder,
            brewer: brewer,
            coffee: coffee,
            temperature: 94,
            grindSetting: 20.0,
            extractionTime: 240,
            amountBeans: 15.0,
            output: 250.0
        )
    }

    // MARK: - CreateRecipe

    @Test func createRecipePersistsRecipe() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)
        let grinder = makeEquipment("C40", type: .grinder, into: context)

        try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: grinder))

        let all = try context.fetch(FetchDescriptor<Recipe>())
        #expect(all.count == 1)
    }

    @Test func createRecipeMapsRequestFields() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)
        let grinder = makeEquipment("C40", type: .grinder, into: context)

        let created = try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: grinder))

        #expect(created.brewer?.persistentModelID == brewer.persistentModelID)
        #expect(created.grinder?.persistentModelID == grinder.persistentModelID)
        #expect(created.minTemperature == 94)
        #expect(created.maxTemperature == 94)
        #expect(created.minGrindSetting == 20.0)
        #expect(created.maxGrindSetting == 20.0)
        #expect(created.minAmountBeans == 15.0)
        #expect(created.maxAmountBeans == 15.0)
        #expect(created.minOutput == 250.0)
        #expect(created.maxOutput == 250.0)
        #expect(created.coffee?.persistentModelID == coffee.persistentModelID)
    }

    @Test func createRecipeReturnsCreatedRecipe() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)
        let grinder = makeEquipment("C40", type: .grinder, into: context)

        let created = try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: grinder))

        let all = try context.fetch(FetchDescriptor<Recipe>())
        #expect(all.map(\.persistentModelID) == [created.persistentModelID])
    }

    @Test func createRecipeRejectsDuplicateEquipmentPair() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)
        let grinder = makeEquipment("C40", type: .grinder, into: context)
        try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: grinder))

        #expect(throws: RecipeError.self) {
            try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: grinder))
        }
        #expect(try context.fetch(FetchDescriptor<Recipe>()).count == 1)
    }

    @Test func createRecipeAllowsSamePairOnAnotherCoffee() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let brewer = makeEquipment("Robot", type: .machine, into: context)
        let grinder = makeEquipment("C40", type: .grinder, into: context)

        try useCase(request: makeCreateRequest(coffee: makeCoffee(into: context), brewer: brewer, grinder: grinder))
        try useCase(request: makeCreateRequest(coffee: makeCoffee(into: context), brewer: brewer, grinder: grinder))

        #expect(try context.fetch(FetchDescriptor<Recipe>()).count == 2)
    }

    @Test func createRecipeAllowsSameBrewerWithAnotherGrinder() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)

        try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: makeEquipment("C40", type: .grinder, into: context)))
        try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: makeEquipment("K-Ultra", type: .grinder, into: context)))

        #expect(try context.fetch(FetchDescriptor<Recipe>()).count == 2)
    }

    @Test func createRecipeSetsLastUsedAndBecomesLastUsedRecipe() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)

        let older = try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: makeEquipment("C40", type: .grinder, into: context)))
        // Backdate so two back-to-back `.now` timestamps can't tie
        older.lastUsed = .now.addingTimeInterval(-3600)
        let created = try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: makeEquipment("K-Ultra", type: .grinder, into: context)))

        #expect(created.lastUsed != nil)
        #expect(coffee.lastUsedRecipe?.persistentModelID == created.persistentModelID)
    }

    // MARK: - UpdateRecipe

    @Test func updateRecipeReplacesRangesWithNewValues() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = UpdateRecipe(repository: repository)
        let recipe = makeWideRecipe(into: context)
        let request = UpdateRecipeRequest(
            temperature: 91,
            grindSetting: 9.5,
            extractionTime: 31,
            amountBeans: 18.5,
            output: 36.0
        )

        let result = try useCase(recipe: recipe, request: request)

        #expect(result.persistentModelID == recipe.persistentModelID)
        #expect(recipe.minTemperature == 91)
        #expect(recipe.maxTemperature == 91)
        #expect(recipe.minGrindSetting == 9.5)
        #expect(recipe.maxGrindSetting == 9.5)
        #expect(recipe.minExtractionTime == 31)
        #expect(recipe.maxExtractionTime == 31)
        #expect(recipe.minAmountBeans == 18.5)
        #expect(recipe.maxAmountBeans == 18.5)
        #expect(recipe.minOutput == 36.0)
        #expect(recipe.maxOutput == 36.0)
    }

    @Test func updateRecipeKeepsAllRangesWhenNothingChanged() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = UpdateRecipe(repository: repository)
        let recipe = makeWideRecipe(into: context)

        try useCase(recipe: recipe, request: makeUnchangedRequest(for: recipe))

        #expect(recipe.minTemperature == 88)
        #expect(recipe.maxTemperature == 98)
        #expect(recipe.minGrindSetting == 7.0)
        #expect(recipe.maxGrindSetting == 12.0)
        #expect(recipe.minExtractionTime == 22)
        #expect(recipe.maxExtractionTime == 38)
        #expect(recipe.minAmountBeans == 16.0)
        #expect(recipe.maxAmountBeans == 20.0)
        #expect(recipe.minOutput == 28.0)
        #expect(recipe.maxOutput == 40.0)
    }

    @Test func updateRecipeReplacesOnlyTheChangedRange() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = UpdateRecipe(repository: repository)
        let recipe = makeWideRecipe(into: context)

        try useCase(recipe: recipe, request: makeUnchangedRequest(for: recipe, temperature: 95))

        #expect(recipe.minTemperature == 95)
        #expect(recipe.maxTemperature == 95)
        #expect(recipe.minGrindSetting == 7.0)
        #expect(recipe.maxGrindSetting == 12.0)
        #expect(recipe.minAmountBeans == 16.0)
        #expect(recipe.maxAmountBeans == 20.0)
    }

    @Test func updateRequestIgnoresStepperRoundingErrors() throws {
        let (_, context) = try prepareEnvironment()
        let recipe = makeWideRecipe(into: context)

        let request = makeUnchangedRequest(for: recipe, amountBeans: recipe.amountBeans.nextUp)

        #expect(request.amountBeans == nil)
    }

    @Test func updateRecipeKeepsItsEquipment() throws {
        let (repository, context) = try prepareEnvironment()
        let create = CreateRecipe(repository: repository)
        let useCase = UpdateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)
        let grinder = makeEquipment("C40", type: .grinder, into: context)
        let recipe = try create(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: grinder))

        try useCase(recipe: recipe, request: UpdateRecipeRequest(temperature: 93))

        #expect(recipe.minTemperature == 93)
        #expect(recipe.brewer?.persistentModelID == brewer.persistentModelID)
        #expect(recipe.grinder?.persistentModelID == grinder.persistentModelID)
    }

    // What the form sends when it is saved with the values it loaded.
    private func makeUnchangedRequest(for recipe: Recipe, temperature: Int? = nil, amountBeans: Double? = nil) -> UpdateRecipeRequest {
        UpdateRecipeRequest(
            changing: recipe,
            temperature: temperature ?? recipe.temperature,
            grindSetting: recipe.grindSetting,
            extractionTime: recipe.extractionTime,
            amountBeans: amountBeans ?? recipe.amountBeans,
            output: recipe.output
        )
    }

    // MARK: - DeleteRecipe

    @Test func deleteRecipeRemovesFromStore() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = DeleteRecipe(repository: repository)
        let recipe = makeWideRecipe(into: context)
        try context.save()

        try useCase(recipe: recipe)

        let remaining = try context.fetch(FetchDescriptor<Recipe>())
        #expect(remaining.isEmpty)
    }

    @Test func deleteRecipeKeepsItsBrewsWithoutARecipe() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = DeleteRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let recipe = makeWideRecipe(into: context)
        let brew = Brew(
            date: .now, beanAge: 10, amountCoffee: 18, grindSetting: 9, temperature: 93,
            extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp
        )
        coffee.recipes.append(recipe)
        coffee.brews.append(brew)
        brew.recipe = recipe
        try context.save()

        try useCase(recipe: recipe)

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let brews = try ModelContext(context.container).fetch(FetchDescriptor<Brew>())
        #expect(brews.count == 1)
        #expect(brews.first?.recipe == nil)
        #expect(brews.first?.coffee?.name == "Ethiopia")
    }

    // MARK: - CalibrateRecipe

    @Test func calibrateRecipeLockAllRanges() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CalibrateRecipe(repository: repository)
        let recipe = makeWideRecipe(into: context)
        let request = CalibrateRecipeRequest(
            recipe: recipe,
            temperature: 93,
            grindSetting: 9.0,
            extractionTime: 30,
            amountBeans: 18.0,
            output: 33.0
        )

        try useCase(request: request)

        #expect(recipe.minTemperature == 93)
        #expect(recipe.maxTemperature == 93)
        #expect(recipe.minGrindSetting == 9.0)
        #expect(recipe.maxGrindSetting == 9.0)
        #expect(recipe.minExtractionTime == 30)
        #expect(recipe.maxExtractionTime == 30)
        #expect(recipe.minAmountBeans == 18.0)
        #expect(recipe.maxAmountBeans == 18.0)
        #expect(recipe.minOutput == 33.0)
        #expect(recipe.maxOutput == 33.0)
    }

    @Test func calibrateRecipeCollapsesPreviouslyWideRanges() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CalibrateRecipe(repository: repository)
        let recipe = makeWideRecipe(into: context)  // min/max are far apart
        let request = CalibrateRecipeRequest(
            recipe: recipe,
            temperature: 93,
            grindSetting: 9.0,
            extractionTime: 30,
            amountBeans: 18.0,
            output: 33.0
        )

        try useCase(request: request)

        #expect(recipe.minTemperature == recipe.maxTemperature)
        #expect(recipe.minGrindSetting == recipe.maxGrindSetting)
        #expect(recipe.minExtractionTime == recipe.maxExtractionTime)
        #expect(recipe.minAmountBeans == recipe.maxAmountBeans)
        #expect(recipe.minOutput == recipe.maxOutput)
    }

    @Test func calibrateRecipeReturnsSameRecipe() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CalibrateRecipe(repository: repository)
        let recipe = makeWideRecipe(into: context)
        let request = CalibrateRecipeRequest(
            recipe: recipe,
            temperature: 93,
            grindSetting: 9.0,
            extractionTime: 30,
            amountBeans: 18.0,
            output: 33.0
        )

        let result = try useCase(request: request)

        #expect(result.persistentModelID == recipe.persistentModelID)
    }

    // MARK: - Stored values

    @Test func recipeUseCasesStoreValuesRoundedToOneDecimal() throws {
        let (repository, context) = try prepareEnvironment()
        let noisy = 18.500000000000007
        let recipe = try CreateRecipe(repository: repository)(request: CreateRecipeRequest(
            grinder: makeEquipment("C40", type: .grinder, into: context),
            brewer: makeEquipment("Robot", type: .machine, into: context),
            coffee: makeCoffee(into: context),
            temperature: 94,
            grindSetting: noisy,
            extractionTime: 30,
            amountBeans: noisy,
            output: noisy
        ))
        func expectRounded(_ value: Double) {
            #expect([recipe.minGrindSetting, recipe.maxGrindSetting] == [value, value])
            #expect([recipe.minAmountBeans, recipe.maxAmountBeans] == [value, value])
            #expect([recipe.minOutput, recipe.maxOutput] == [value, value])
        }
        expectRounded(18.5)

        try UpdateRecipe(repository: repository)(recipe: recipe, request: UpdateRecipeRequest(
            grindSetting: noisy + 1, amountBeans: noisy + 1, output: noisy + 1
        ))
        expectRounded(19.5)

        try CalibrateRecipe(repository: repository)(request: CalibrateRecipeRequest(
            recipe: recipe, temperature: 94, grindSetting: noisy, extractionTime: 30, amountBeans: noisy, output: noisy
        ))
        expectRounded(18.5)
    }

    // MARK: - Recipe.grindSetting rounding

    private func makeRecipe(grinder: Equipment?, into context: ModelContext) -> Recipe {
        let recipe = makeWideRecipe(into: context)
        recipe.minGrindSetting = 9.5
        recipe.maxGrindSetting = 10.0
        recipe.grinder = grinder
        return recipe
    }

    private func makeGrinder(isStepless: Bool, into context: ModelContext) -> Equipment {
        let grinder = Equipment(
            name: "C40",
            brand: "Comandante",
            type: EquipmentType.grinder.rawValue,
            notes: "",
            grinderOptions: GrinderOptions(isStepless: isStepless, startingPoint: 10)
        )
        context.insert(grinder)
        return grinder
    }

    @Test func grindSettingRoundsToWholeNumberForSteppedGrinder() throws {
        let (_, context) = try prepareEnvironment()
        let recipe = makeRecipe(grinder: makeGrinder(isStepless: false, into: context), into: context)

        #expect(recipe.grindSetting == 10)
        #expect(recipe.grindFractionDigits == 0)
    }

    @Test func grindSettingRoundsToOneDecimalForSteplessGrinder() throws {
        let (_, context) = try prepareEnvironment()
        let recipe = makeRecipe(grinder: makeGrinder(isStepless: true, into: context), into: context)

        #expect(recipe.grindSetting == 9.8)
        #expect(recipe.grindFractionDigits == 1)
    }

    @Test func grindSettingRoundsToWholeNumberWithoutGrinder() throws {
        let (_, context) = try prepareEnvironment()
        let recipe = makeRecipe(grinder: nil, into: context)

        #expect(recipe.grindSetting == 10)
        #expect(recipe.grindFractionDigits == 0)
    }

    // MARK: - Equipment types

    @Test func createRecipeRejectsEquipmentOfTheWrongType() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateRecipe(repository: repository)
        let coffee = makeCoffee(into: context)
        let brewer = makeEquipment("Robot", type: .machine, into: context)
        let grinder = makeEquipment("C40", type: .grinder, into: context)
        let kettle = makeEquipment("Stagg", type: .kettle, into: context)

        #expect(throws: RecipeError.self) {
            try useCase(request: makeCreateRequest(coffee: coffee, brewer: brewer, grinder: kettle))
        }
        #expect(throws: RecipeError.self) {
            try useCase(request: makeCreateRequest(coffee: coffee, brewer: kettle, grinder: grinder))
        }
        #expect(try context.fetchCount(FetchDescriptor<Recipe>()) == 0)
    }
}
