//
//  CurrentCoffeeTests.swift
//  coffee-journey
//

import Foundation
import SwiftData
import Testing
@testable import CoffeeCore


struct CurrentCoffeeTests {

    private let context = ModelContext(ContainerFactory.createInMemory())
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let roastDate = Date(timeIntervalSince1970: 1_799_000_000)

    private func insertCoffee(_ name: String, amountLeft: Double = 100, brewedDaysAgo: [Double]) throws {
        let coffee = Coffee(
            name: name, roaster: "Roaster", roastCategory: "medium", amount: 250, amountLeft: amountLeft,
            lastRefill: now, brews: [], recipes: [], totalBrews: 0, brewsSinceRefill: 0,
            roastDate: roastDate, rating: 3, notes: ""
        )
        context.insert(coffee)
        for days in brewedDaysAgo {
            let brew = Brew(date: now.addingTimeInterval(-days * 24 * 60 * 60), beanAge: nil, amountCoffee: 18,
                            grindSetting: 10, temperature: 94, extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp)
            context.insert(brew)
            brew.coffee = coffee
        }
        try context.save()
    }

    @Test func `the coffee brewed last is the current one`() throws {
        try insertCoffee("Older", brewedDaysAgo: [2, 3, 12])
        try insertCoffee("Latest", brewedDaysAgo: [1, 9])
        try insertCoffee("Never brewed", brewedDaysAgo: [])

        #expect(try CurrentCoffee(in: context)
            == CurrentCoffee(name: "Latest", amountLeft: 100, brewsLeft: 5, roastDate: roastDate))
    }

    @Test func `a coffee that is used up is left out`() throws {
        try insertCoffee("With beans", brewedDaysAgo: [2])
        try insertCoffee("Used up", amountLeft: 0, brewedDaysAgo: [1])

        #expect(try CurrentCoffee(in: context)?.name == "With beans")
    }

    @Test func `there is no current coffee without a brew`() throws {
        try insertCoffee("Never brewed", brewedDaysAgo: [])

        #expect(try CurrentCoffee(in: context) == nil)
    }
}
