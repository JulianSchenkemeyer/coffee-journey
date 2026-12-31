//
//  CoffeeUseCasesTests.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 11.03.26.
//
import Foundation
import Testing
import SwiftData
@testable import CoffeeCore


struct CoffeeUseCasesTests {

    // MARK: - Helpers

    private func prepareEnvironment() throws -> (SwiftDataCoffeeRepository, ModelContext) {
        let container = ContainerFactory.createInMemory()
        let context = ModelContext(container)
        let persistenceContext = SwiftDataPersistenceContext(modelContext: context)
        let repository = SwiftDataCoffeeRepository(persistenceContext: persistenceContext)
        return (repository, context)
    }

    @discardableResult
    private func makeCoffee(name: String = "Ethiopia", amountLeft: Double = 250.0, into context: ModelContext) -> Coffee {
        let coffee = Coffee(
            name: name,
            roaster: "Blue Bottle",
            roastCategory: RoastCategory.light.rawValue,
            amount: amountLeft,
            amountLeft: amountLeft,
            lastRefill: .now,
            brews: [],
            recipes: [],
            totalBrews: 0,
            brewsSinceRefill: 3,
            roastDate: .now,
            rating: 0.0,
            notes: ""
        )
        context.insert(coffee)
        return coffee
    }

    private func makeRefillRequest(
        amount: Double = 200,
        roastDate: Date = .now,
        keepsOldBeans: Bool = true
    ) -> RefillRequest {
        RefillRequest(amount: amount, roastDate: roastDate, keepsOldBeans: keepsOldBeans)
    }

    private func makeCreateRequest(
        name: String = "Kenya AA",
        roaster: String = "Onyx",
        amount: Double = 200,
        roastDate: Date = .now,
        rating: Double = 0
    ) -> CreateCoffeeRequest {
        CreateCoffeeRequest(
            name: name,
            roaster: roaster,
            roastCategory: .medium,
            amount: amount,
            roastDate: roastDate,
            rating: rating,
            notes: ""
        )
    }

    // MARK: - CreateCoffee

    @Test func createCoffeePersistsCoffee() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateCoffee(repository: repository)

        try useCase(request: makeCreateRequest())

        let all = try context.fetch(FetchDescriptor<Coffee>())
        #expect(all.count == 1)
    }

    @Test func createCoffeeMapsRequestFields() throws {
        let (repository, _) = try prepareEnvironment()
        let useCase = CreateCoffee(repository: repository)
        let request = makeCreateRequest(name: "Kenya AA", roaster: "Onyx")

        let created = try useCase(request: request)

        #expect(created.name == "Kenya AA")
        #expect(created.roaster == "Onyx")
        #expect(created.roastCategory == RoastCategory.medium.rawValue)
        #expect(created.amountLeft == 200.0)
        #expect(created.totalBrews == 0)
        #expect(created.brewsSinceRefill == 0)
    }

    @Test func createCoffeeReturnsCreatedCoffee() throws {
        let (repository, _) = try prepareEnvironment()
        let useCase = CreateCoffee(repository: repository)

        let created = try useCase(request: makeCreateRequest())

        #expect(created.name == "Kenya AA")
    }

    // MARK: - UpdateCoffee

    @Test func updateCoffeeAppliesRequestFields() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = UpdateCoffee(repository: repository)
        let coffee = makeCoffee(name: "Old Name", into: context)
        let request = UpdateCoffeeRequest(
            name: "New Name",
            roaster: "New Roaster",
            roastCategory: .dark,
            rating: 4.5,
            notes: "Updated notes"
        )

        try useCase(coffee: coffee, request: request)

        #expect(coffee.name == "New Name")
        #expect(coffee.roaster == "New Roaster")
        #expect(coffee.roastCategory == RoastCategory.dark.rawValue)
        #expect(coffee.rating == 4.5)
        #expect(coffee.notes == "Updated notes")
    }

    @Test func updateCoffeeReturnsSameCoffee() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = UpdateCoffee(repository: repository)
        let coffee = makeCoffee(into: context)
        let request = UpdateCoffeeRequest(
            name: "Updated",
            roaster: "Updated",
            roastCategory: .light,
            rating: 0.0,
            notes: ""
        )

        let result = try useCase(coffee: coffee, request: request)

        #expect(result.persistentModelID == coffee.persistentModelID)
    }

    // MARK: - Rules

    @Test func createCoffeeRejectsInvalidValues() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CreateCoffee(repository: repository)
        makeCoffee(name: "Ethiopia", into: context)
        try context.save()
        let tomorrow = Date.now.addingTimeInterval(24 * 60 * 60)

        let rejected: [(CreateCoffeeRequest, CoffeeError)] = [
            (makeCreateRequest(name: "  "), .missingNameOrRoaster),
            (makeCreateRequest(roaster: ""), .missingNameOrRoaster),
            (makeCreateRequest(name: " ethiopia ", roaster: "blue bottle"), .duplicate),
            (makeCreateRequest(amount: -5), .invalidAmount),
            (makeCreateRequest(rating: 99), .invalidRating),
            (makeCreateRequest(roastDate: tomorrow), .roastedInFuture),
        ]
        for (request, error) in rejected {
            let thrown = #expect(throws: CoffeeError.self) { try useCase(request: request) }
            #expect(thrown == error)
        }
        #expect(try context.fetchCount(FetchDescriptor<Coffee>()) == 1)
    }

    @Test func coffeeNamesAreStoredWithoutSurroundingSpaces() throws {
        let (repository, _) = try prepareEnvironment()

        let coffee = try CreateCoffee(repository: repository)(request: makeCreateRequest(name: " Kenya AA ", roaster: "Onyx\n"))

        #expect(coffee.name == "Kenya AA")
        #expect(coffee.roaster == "Onyx")
    }

    @Test func updateCoffeeRejectsInvalidValuesAndChangesNothing() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = UpdateCoffee(repository: repository)
        let coffee = makeCoffee(name: "Kenya", into: context)
        makeCoffee(name: "Ethiopia", into: context)
        try context.save()

        let rejected: [(String, Double, CoffeeError)] = [
            ("", 3, .missingNameOrRoaster), ("Ethiopia", 3, .duplicate), ("Kenya AB", 6, .invalidRating),
        ]
        for (name, rating, error) in rejected {
            let thrown = #expect(throws: CoffeeError.self) {
                try useCase(coffee: coffee, request: UpdateCoffeeRequest(
                    name: name, roaster: "Blue Bottle", roastCategory: .dark, rating: rating, notes: "Changed"
                ))
            }
            #expect(thrown == error)
        }
        #expect(coffee.name == "Kenya")
        #expect(coffee.notes == "")
    }

    @Test func updateCoffeeMayKeepItsOwnName() throws {
        let (repository, context) = try prepareEnvironment()
        let coffee = makeCoffee(name: "Kenya", into: context)
        try context.save()

        try UpdateCoffee(repository: repository)(coffee: coffee, request: UpdateCoffeeRequest(
            name: "Kenya", roaster: "Blue Bottle", roastCategory: .dark, rating: 4, notes: ""
        ))

        #expect(coffee.rating == 4)
    }

    @Test func refillBeansRejectsEmptyRefillsAndFutureRoastDates() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = RefillBeans(repository: repository)
        let coffee = makeCoffee(amountLeft: 50, into: context)
        let tomorrow = Date.now.addingTimeInterval(24 * 60 * 60)

        let noBeans = #expect(throws: CoffeeError.self) {
            try useCase(coffee: coffee, request: makeRefillRequest(amount: 0))
        }
        #expect(noBeans == .invalidAmount)
        let futureRoast = #expect(throws: CoffeeError.self) {
            try useCase(coffee: coffee, request: makeRefillRequest(roastDate: tomorrow))
        }
        #expect(futureRoast == .roastedInFuture)
        // The amount is checked first.
        let both = #expect(throws: CoffeeError.self) {
            try useCase(coffee: coffee, request: makeRefillRequest(amount: 0, roastDate: tomorrow))
        }
        #expect(both == .invalidAmount)
        #expect(coffee.amountLeft == 50)
        #expect(coffee.brewsSinceRefill == 3)
        #expect(coffee.refills.count == 1)
        // A later save must not store anything left over from the rejected refills.
        try context.save()
        #expect(try ModelContext(context.container).fetchCount(FetchDescriptor<Refill>()) == 1)
    }

    // MARK: - DeleteCoffee

    @Test func deleteCoffeeRemovesFromStore() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = DeleteCoffee(repository: repository)
        let coffee = makeCoffee(into: context)
        try context.save()

        try useCase(coffee: coffee)

        let remaining = try context.fetch(FetchDescriptor<Coffee>())
        #expect(remaining.isEmpty)
    }

    @Test func `deleting a coffee deletes its refills, recipes and brews but keeps equipment`() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = DeleteCoffee(repository: repository)
        let coffee = makeCoffee(name: "Deleted", into: context)
        let other = makeCoffee(name: "Kept", into: context)
        let brewer = Equipment(name: "Robot", brand: "Cafelat", type: EquipmentType.machine.rawValue, notes: "")
        let grinder = Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: "")
        for owner in [coffee, other] {
            let recipe = Recipe(
                minTemperature: 90, maxTemperature: 94, minGrindSetting: 9, maxGrindSetting: 10,
                minExtractionTime: 28, maxExtractionTime: 32, minBeans: 18, maxBeans: 18,
                minOutput: 36, maxOutput: 36, brewer: brewer, grinder: grinder
            )
            let brew = Brew(
                date: .now, beanAge: 10, amountCoffee: 18, grindSetting: 9, temperature: 93,
                extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp
            )
            owner.recipes.append(recipe)
            owner.brews.append(brew)
            brew.recipe = recipe
        }
        try context.save()

        try useCase(coffee: coffee)

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let stored = ModelContext(context.container)
        #expect(try stored.fetch(FetchDescriptor<Refill>()).map(\.coffee?.name) == ["Kept"])
        #expect(try stored.fetch(FetchDescriptor<Recipe>()).map(\.coffee?.name) == ["Kept"])
        #expect(try stored.fetch(FetchDescriptor<Brew>()).map(\.coffee?.name) == ["Kept"])
        #expect(try stored.fetchCount(FetchDescriptor<Equipment>()) == 2)
    }

    // MARK: - CheckCoffeeExists

    @Test func checkExistsReturnsTrueForDuplicate() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CheckCoffeeExists(repository: repository)
        makeCoffee(name: "Ethiopia", into: context)
        try context.save()

        let result = try useCase(name: "Ethiopia", roaster: "Blue Bottle", excluding: nil)

        #expect(result == true)
    }

    @Test func checkExistsReturnsFalseWhenNoCoffeeMatches() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CheckCoffeeExists(repository: repository)
        makeCoffee(name: "Ethiopia", into: context)
        try context.save()

        let result = try useCase(name: "Kenya AA", roaster: "Onyx", excluding: nil)

        #expect(result == false)
    }

    @Test func checkExistsReturnsFalseWhenExcludingSelf() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = CheckCoffeeExists(repository: repository)
        let coffee = makeCoffee(name: "Ethiopia", into: context)
        try context.save()

        let result = try useCase(name: "Ethiopia", roaster: "Blue Bottle", excluding: coffee)

        #expect(result == false)
    }

    // MARK: - RefillBeans

    @Test func refillBeansKeepingOldBeansAddsAmount() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = RefillBeans(repository: repository)
        let coffee = makeCoffee(amountLeft: 50.0, into: context)

        try useCase(coffee: coffee, request: makeRefillRequest(keepsOldBeans: true))

        #expect(coffee.amountLeft == 250.0)
    }

    @Test func refillBeansWithoutKeepingOldBeansReplacesAmount() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = RefillBeans(repository: repository)
        let coffee = makeCoffee(amountLeft: 50.0, into: context)

        try useCase(coffee: coffee, request: makeRefillRequest(keepsOldBeans: false))

        #expect(coffee.amountLeft == 200.0)
    }

    @Test func refillBeansResetsBrewsSinceRefill() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = RefillBeans(repository: repository)
        let coffee = makeCoffee(into: context)   // starts with brewsSinceRefill = 3

        try useCase(coffee: coffee, request: makeRefillRequest())

        #expect(coffee.brewsSinceRefill == 0)
    }

    @Test func refillBeansStoresTheRefillWithTheCurrentDate() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = RefillBeans(repository: repository)
        let coffee = makeCoffee(into: context)
        coffee.lastRefill = Date(timeIntervalSinceReferenceDate: 700_000_000)
        let roastDate = Date(timeIntervalSinceReferenceDate: 800_000_000)

        let start = Date.now
        try useCase(coffee: coffee, request: makeRefillRequest(roastDate: roastDate))
        let end = Date.now

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let stored = try #require(try ModelContext(context.container).fetch(FetchDescriptor<Coffee>()).first)
        let refill = try #require(stored.refills.first { $0.roastDate == roastDate })
        #expect(stored.refills.count == 2)
        #expect((start...end).contains(refill.date))
        #expect(refill.amount == 200)
        #expect(stored.lastRefill == refill.date)
    }

    @Test func refillBeansAppendsRefillToHistory() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = RefillBeans(repository: repository)
        let coffee = makeCoffee(into: context)

        try useCase(coffee: coffee, request: makeRefillRequest())

        // coffee already has one refill from its init, so we expect 2 total
        #expect(coffee.refills.count == 2)
    }

    @Test func refillBeansReturnsCoffee() throws {
        let (repository, context) = try prepareEnvironment()
        let useCase = RefillBeans(repository: repository)
        let coffee = makeCoffee(into: context)

        let result = try useCase(coffee: coffee, request: makeRefillRequest())

        #expect(result.persistentModelID == coffee.persistentModelID)
    }
    
    // MARK: EmptyBeans
    
    @Test func emptyBeansEmptiesBeans() throws {
        let (repository, context) = try prepareEnvironment()
        let emptyBeans = EmptyBeans(repository: repository)
        let coffee = makeCoffee(amountLeft: 250, into: context)
        
        try emptyBeans(coffee: coffee)
        
        #expect(coffee.amountLeft == 0.0)
        #expect(coffee.amount == 250.0)
    }
    
    @Test func emptyBeansDoesNotAddRefill() throws {
        let (repository, context) = try prepareEnvironment()
        let emptyBeans = EmptyBeans(repository: repository)
        let coffee = makeCoffee(amountLeft: 250, into: context)
        
        #expect(coffee.refills.count == 1)
        
        try emptyBeans(coffee: coffee)
        
        #expect(coffee.refills.count == 1)
    }
}
