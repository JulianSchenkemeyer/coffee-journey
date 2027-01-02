//
//  CoffeeShelfTests.swift
//  coffee-journey
//

import Foundation
import SwiftData
import Testing
@testable import CoffeeCore


struct CoffeeShelfTests {

    private let context = ModelContext(ContainerFactory.createInMemory())
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func daysAgo(_ days: Double) -> Date { now.addingTimeInterval(-days * 24 * 60 * 60) }

    /// Without a roast date, the coffee has no refill.
    @discardableResult
    private func insertCoffee(_ name: String, roaster: String = "Roaster", amountLeft: Double = 100,
                              roastedDaysAgo days: Double? = 20) -> Coffee {
        let coffee = Coffee(
            name: name, roaster: roaster, roastCategory: "dark", amount: 250, amountLeft: amountLeft,
            lastRefill: daysAgo(10), brews: [], recipes: [], totalBrews: 0, brewsSinceRefill: 0,
            roastDate: now, rating: 3, notes: ""
        )
        context.insert(coffee)
        coffee.refills = days.map { [Refill(amount: 250, roastDate: daysAgo($0), date: daysAgo(10))] } ?? []
        return coffee
    }

    private func insertBrew(of coffee: Coffee, daysAgo days: Double, amount: Double) {
        let brew = Brew(date: daysAgo(days), beanAge: nil, amountCoffee: amount, grindSetting: 10, temperature: 94,
                        extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp)
        context.insert(brew)
        brew.coffee = coffee
    }

    private func names() throws -> [String] {
        try context.save()
        return try CoffeeShelf(in: context).items.map(\.name)
    }

    @Test func `a coffee that is used up is left out`() throws {
        insertCoffee("With beans")
        insertCoffee("Used up", amountLeft: 0)

        #expect(try names() == ["With beans"])
    }

    @Test func `the oldest roast is first and a missing roast date last`() throws {
        insertCoffee("A", roastedDaysAgo: nil)
        insertCoffee("B", roastedDaysAgo: 5)
        insertCoffee("C", roastedDaysAgo: 40)
        insertCoffee("D", roastedDaysAgo: 12)

        #expect(try names() == ["C", "D", "B", "A"])
    }

    @Test func `coffees with the same roast date are sorted by roaster and then name`() throws {
        insertCoffee("B", roaster: "Second")
        insertCoffee("C", roaster: "First")
        insertCoffee("A", roaster: "Second")
        insertCoffee("D", roaster: "First")

        #expect(try names() == ["C", "D", "A", "B"])
    }

    @Test func `the time of the roast date doesn't change the order`() {
        let day = Calendar.current.startOfDay(for: now)
        func item(_ name: String, hour: Double) -> CoffeeShelf.Item {
            CoffeeShelf.Item(roaster: "Roaster", name: name, roast: .dark, roastDate: day.addingTimeInterval(hour * 60 * 60),
                             amountLeft: 100, fractionLeft: 1, brewsLeft: nil)
        }

        #expect(CoffeeShelf(items: [item("B", hour: 8), item("A", hour: 20)]).items.map(\.name) == ["A", "B"])
    }

    @Test func `an item has the values of the shelf in the app`() throws {
        let coffee = insertCoffee("Coffee", amountLeft: 110)
        insertBrew(of: coffee, daysAgo: 12, amount: 30)
        insertBrew(of: coffee, daysAgo: 2, amount: 20)
        insertBrew(of: coffee, daysAgo: 1, amount: 20)
        try context.save()

        let item = try #require(try CoffeeShelf(in: context).items.first)

        #expect(item.roaster == "Roaster")
        #expect(item.name == "Coffee")
        #expect(item.roast == .dark)
        #expect(item.amountLeft == 110)
        // 40 g were brewed since the refill.
        #expect(item.fractionLeft == 110.0 / 150)
        // 110 g at 23.3 g per brew.
        #expect(item.brewsLeft == 4)
    }

    @Test func `the share left counts from the newest refill, even if the coffee has an older date`() throws {
        let coffee = insertCoffee("Coffee", amountLeft: 90)
        #expect(coffee.lastRefill == daysAgo(10))
        coffee.refills.append(Refill(amount: 100, roastDate: daysAgo(8), date: daysAgo(3)))
        insertBrew(of: coffee, daysAgo: 5, amount: 60)
        insertBrew(of: coffee, daysAgo: 1, amount: 10)
        try context.save()

        #expect(try CoffeeShelf(in: context).items.first?.fractionLeft == 0.9)
    }

    @Test func `a coffee that was never brewed has grams but no brews left`() throws {
        insertCoffee("Coffee", amountLeft: 250)
        try context.save()

        let item = try #require(try CoffeeShelf(in: context).items.first)

        #expect(item.amountLeft == 250)
        #expect(item.fractionLeft == 1)
        #expect(item.brewsLeft == nil)
    }

    @Test func `the roast date is that of the newest refill`() throws {
        let coffee = insertCoffee("Coffee", roastedDaysAgo: 30)
        // Newer beans can be older since the roast.
        coffee.refills.append(Refill(amount: 250, roastDate: daysAgo(45), date: daysAgo(3)))
        coffee.refills.append(Refill(amount: 250, roastDate: daysAgo(15), date: daysAgo(14)))
        try context.save()

        #expect(try CoffeeShelf(in: context).items.first?.roastDate == daysAgo(45))
    }
}
