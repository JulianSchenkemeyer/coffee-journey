//
//  AppLinkHandlerTests.swift
//  coffee-journey
//

import CoffeeCore
import SwiftData
import Testing
@testable import coffee_journey


struct AppLinkHandlerTests {
    private let context: ModelContext
    private let useCases: UseCases
    private let sheetCoordinator = SheetCoordinator()

    init() {
        context = ModelContext(ContainerFactory.createInMemory())
        useCases = UseCaseFactory.makeAll(context: context)
    }

    private func addCoffee(_ name: String) throws -> Coffee {
        try useCases.coffee.create(CoffeeDraft(name: name, roaster: "Roaster").createRequest)
    }

    private func brew(_ coffee: Coffee) async throws {
        let recipe = Recipe(temperature: 93, grindSetting: 10, extractionTime: 30, input: 18, output: 36)
        let request = try #require(BrewDraft(recipe: recipe).request(for: coffee, rating: .thumbsUp))
        _ = try await useCases.brew.brew(request)
    }

    @Test func `the link to the next brew opens the brew form for the coffee brewed last`() async throws {
        let coffees = try ["First", "Brewed last", "Never brewed"].map(addCoffee)
        try await brew(coffees[0])
        try await brew(coffees[1])

        try sheetCoordinator.open(.nextBrew, in: context)

        guard case .brew(let coffee, let recipe) = sheetCoordinator.activeSheet else {
            Issue.record("The brew form is not open")
            return
        }
        #expect(coffee == coffees[1])
        // The form then starts with the recipe used last, as the widget does.
        #expect(recipe == nil)
    }

    @Test func `a link leaves an open sheet as it is`() async throws {
        let open = try addCoffee("In the open form")
        try await brew(addCoffee("Brewed last"))
        sheetCoordinator.present(.brew(open, nil))

        try sheetCoordinator.open(.nextBrew, in: context)

        guard case .brew(let coffee, _) = sheetCoordinator.activeSheet else {
            Issue.record("The brew form is not open")
            return
        }
        #expect(coffee == open)
    }

    @Test func `nothing opens without a coffee to brew`() throws {
        _ = try addCoffee("Never brewed")

        try sheetCoordinator.open(.nextBrew, in: context)

        #expect(sheetCoordinator.activeSheet == nil)
    }
}
