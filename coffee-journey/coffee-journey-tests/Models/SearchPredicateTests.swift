//
//  SearchPredicateTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import coffee_journey


@MainActor
struct SearchPredicateTests {
    private let context = ModelContext(ContainerFactory.createInMemory())

    private func addCoffee(_ name: String, roaster: String) {
        context.insert(Coffee(
            name: name, roaster: roaster, roastCategory: RoastCategory.light.rawValue,
            amount: 250, amountLeft: 250, lastRefill: .now, brews: [], recipes: [],
            totalBrews: 0, brewsSinceRefill: 0, roastDate: .now, rating: 0, notes: ""
        ))
    }

    private func addEquipment(_ name: String, brand: String, type: EquipmentType) {
        context.insert(Equipment(name: name, brand: brand, type: type.rawValue, notes: ""))
    }

    private func coffees(matching term: String) throws -> [String] {
        let predicate = try #require(Coffee.search(for: term))
        return try context.fetch(FetchDescriptor(predicate: predicate)).map(\.name).sorted()
    }

    private func equipment(matching predicate: Predicate<Equipment>?) throws -> [String] {
        try context.fetch(FetchDescriptor(predicate: predicate)).map(\.name).sorted()
    }

    @Test(arguments: ["", "   ", "\n"])
    func blankTermHasNoPredicate(term: String) {
        #expect(Coffee.search(for: term) == nil)
        #expect(Equipment.search(for: term) == nil)
    }

    @Test func coffeeSearchMatchesNameAndRoaster() throws {
        addCoffee("Yirgacheffe", roaster: "Onyx")
        addCoffee("Café Onyx Blend", roaster: "Elbgold")
        addCoffee("Kenya AA", roaster: "Elbgold")

        #expect(try coffees(matching: "onyx") == ["Café Onyx Blend", "Yirgacheffe"])
        #expect(try coffees(matching: "ELBGOLD") == ["Café Onyx Blend", "Kenya AA"])
        #expect(try coffees(matching: "decaf").isEmpty)
    }

    @Test func coffeeSearchIgnoresAccentsAndSurroundingSpaces() throws {
        addCoffee("Café Blend", roaster: "Elbgold")

        #expect(try coffees(matching: "  cafe ") == ["Café Blend"])
    }

    @Test func equipmentSearchMatchesNameBrandAndType() throws {
        addEquipment("Robot", brand: "Cafelat", type: .machine)
        addEquipment("C40", brand: "Comandante", type: .grinder)

        #expect(try equipment(matching: Equipment.search(for: "robot")) == ["Robot"])
        #expect(try equipment(matching: Equipment.search(for: "comandante")) == ["C40"])
        #expect(try equipment(matching: Equipment.search(for: EquipmentType.grinder.rawValue)) == ["C40"])
    }

    @Test func brewerAndGrinderPredicatesSelectByType() throws {
        addEquipment("Robot", brand: "Cafelat", type: .machine)
        addEquipment("C40", brand: "Comandante", type: .grinder)
        addEquipment("Stagg", brand: "Fellow", type: .kettle)

        #expect(try equipment(matching: Equipment.isBrewer) == ["Robot"])
        #expect(try equipment(matching: Equipment.isGrinder) == ["C40"])
    }

    @Test(arguments: ["machine", "Espresso Machine", "maschine"])
    func equipmentSearchMatchesTheTypeAsShown(term: String) throws {
        addEquipment("Robot", brand: "Cafelat", type: .machine)
        addEquipment("C40", brand: "Comandante", type: .grinder)

        #expect(try equipment(matching: Equipment.search(for: term)) == ["Robot"])
    }
}
