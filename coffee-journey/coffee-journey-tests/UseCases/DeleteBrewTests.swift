//
//  DeleteBrewTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import coffee_journey


@MainActor
struct DeleteBrewTests {
    private let context = ModelContext(ContainerFactory.createInMemory())
    private let lastRefill = Date(timeIntervalSince1970: 1_800_000_000)

    private let coffee: Coffee
    private let grinder: Equipment
    private let brewer: Equipment
    private let recipe: Recipe

    /// A coffee with 200 g left and five brews, two of them since the last refill and maintenance.
    init() throws {
        coffee = Coffee(
            name: "Ethiopia", roaster: "Blue Bottle", roastCategory: RoastCategory.light.rawValue,
            amount: 250, amountLeft: 200, lastRefill: lastRefill, brews: [], recipes: [],
            totalBrews: 5, brewsSinceRefill: 2, roastDate: lastRefill, rating: 0, notes: ""
        )
        grinder = Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: "")
        brewer = Equipment(name: "Robot", brand: "Cafelat", type: EquipmentType.machine.rawValue, notes: "")
        recipe = Recipe(temperature: 93, grindSetting: 9, extractionTime: 30, input: 18, output: 36,
                        brewer: brewer, grinder: grinder)
        context.insert(coffee)
        context.insert(recipe)
        coffee.refills.first?.date = lastRefill
        for equipment in [grinder, brewer] {
            equipment.totalUses = 5
            equipment.usesSinceLastMaintenance = 2
            equipment.lastMaintenance = lastRefill
        }
        try context.save()
    }

    private func makeUseCase(coffeeRepository: (any CoffeeRepository)? = nil) -> DeleteBrew {
        let persistenceContext = SwiftDataPersistenceContext(modelContext: context)
        return DeleteBrew(
            brewRepository: SwiftDataBrewRepository(persistenceContext: persistenceContext),
            coffeeRepository: coffeeRepository ?? SwiftDataCoffeeRepository(persistenceContext: persistenceContext),
            equipmentRepository: SwiftDataEquipmentRepository(persistenceContext: persistenceContext),
            transaction: SwiftDataPersistenceTransaction(persistenceContext: persistenceContext)
        )
    }

    private func addBrew(hoursAfterRefill hours: Double, amount: Double = 18) throws -> Brew {
        let brew = Brew(date: lastRefill.addingTimeInterval(hours * 60 * 60), beanAge: 14, amountCoffee: amount,
                        grindSetting: 9, temperature: 93, extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp)
        context.insert(brew)
        brew.coffee = coffee
        brew.recipe = recipe
        try context.save()
        return brew
    }

    @Test func deletingARecentBrewRestoresBeansAndCounts() async throws {
        let brew = try addBrew(hoursAfterRefill: 1, amount: 18.2)

        try await makeUseCase()(brew: brew)

        #expect(try context.fetchCount(FetchDescriptor<Brew>()) == 0)
        #expect(coffee.amountLeft == 218.2)
        #expect(coffee.totalBrews == 4)
        #expect(coffee.brewsSinceRefill == 1)
        for equipment in [grinder, brewer] {
            #expect(equipment.totalUses == 4)
            #expect(equipment.usesSinceLastMaintenance == 1)
        }
    }

    @Test func deletingABrewFromBeforeTheRefillAndMaintenanceLowersOnlyTheTotals() async throws {
        let brew = try addBrew(hoursAfterRefill: -1)

        try await makeUseCase()(brew: brew)

        #expect(coffee.amountLeft == 200)
        #expect(coffee.totalBrews == 4)
        #expect(coffee.brewsSinceRefill == 2)
        for equipment in [grinder, brewer] {
            #expect(equipment.totalUses == 4)
            #expect(equipment.usesSinceLastMaintenance == 2)
        }
    }

    @Test func anOutdatedLastRefillDoesNotRestoreBeansFromBeforeANewerRefill() async throws {
        let brew = try addBrew(hoursAfterRefill: 1)
        coffee.refills.append(Refill(amount: 250, roastDate: lastRefill, date: lastRefill.addingTimeInterval(7200)))
        try context.save()

        try await makeUseCase()(brew: brew)

        #expect(coffee.amountLeft == 200)
        #expect(coffee.totalBrews == 4)
    }

    @Test func anEmptyCoffeeStaysEmpty() async throws {
        let brew = try addBrew(hoursAfterRefill: 1)
        coffee.amountLeft = 0
        coffee.brewsSinceRefill = 0

        try await makeUseCase()(brew: brew)

        #expect(coffee.amountLeft == 0)
        #expect(coffee.brewsSinceRefill == 0)
        #expect(coffee.totalBrews == 4)
    }

    @Test func countersNeverDropBelowZeroAndMissingOnesStayMissing() async throws {
        let brew = try addBrew(hoursAfterRefill: 1)
        coffee.totalBrews = 0
        grinder.totalUses = 0
        grinder.usesSinceLastMaintenance = 0
        brewer.totalUses = nil
        brewer.usesSinceLastMaintenance = nil

        try await makeUseCase()(brew: brew)

        #expect(coffee.totalBrews == 0)
        #expect(grinder.totalUses == 0)
        #expect(grinder.usesSinceLastMaintenance == 0)
        #expect(brewer.totalUses == nil)
        #expect(brewer.usesSinceLastMaintenance == nil)
    }

    @Test func deletingTwiceRestoresTheBeansOnce() async throws {
        let brew = try addBrew(hoursAfterRefill: 1)
        let useCase = makeUseCase()

        try await useCase(brew: brew)
        try await useCase(brew: brew)

        #expect(coffee.amountLeft == 218)
        #expect(coffee.totalBrews == 4)
    }

    @Test func aBrewWithoutARecipeStillRestoresTheBeans() async throws {
        let brew = try addBrew(hoursAfterRefill: 1)
        brew.recipe = nil

        try await makeUseCase()(brew: brew)

        #expect(coffee.amountLeft == 218)
        #expect(grinder.totalUses == 5)
    }

    // MARK: - Rollback

    private struct DeleteTestError: Error {}

    // The in-memory store cannot fail on demand.
    private struct FailingCoffeeRepository: CoffeeRepository {
        func create(_ coffee: Coffee) throws -> Coffee { throw DeleteTestError() }
        func fetchAll() throws -> [Coffee] { throw DeleteTestError() }
        func update(_ coffee: Coffee) throws -> Coffee { throw DeleteTestError() }
        func delete(_ coffee: Coffee) throws { throw DeleteTestError() }
        func exists(name: String, roaster: String, excluding: Coffee?) throws -> Bool { throw DeleteTestError() }
    }

    @Test func failedDeleteChangesNothing() async throws {
        let brew = try addBrew(hoursAfterRefill: 1)

        await #expect(throws: DeleteTestError.self) {
            try await makeUseCase(coffeeRepository: FailingCoffeeRepository())(brew: brew)
        }
        // A later save must not store anything left over from the failed delete.
        try context.save()

        let stored = ModelContext(context.container)
        #expect(try stored.fetchCount(FetchDescriptor<Brew>()) == 1)
        let storedCoffee = try #require(try stored.fetch(FetchDescriptor<Coffee>()).first)
        #expect(storedCoffee.amountLeft == 200)
        #expect(storedCoffee.totalBrews == 5)
    }
}
