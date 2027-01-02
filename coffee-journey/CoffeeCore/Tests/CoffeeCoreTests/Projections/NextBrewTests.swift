//
//  NextBrewTests.swift
//  coffee-journey
//

import Foundation
import SwiftData
import Testing
@testable import CoffeeCore


struct NextBrewTests {

    private let context = ModelContext(ContainerFactory.createInMemory())
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func daysAgo(_ days: Double) -> Date { now.addingTimeInterval(-days * 24 * 60 * 60) }

    @discardableResult
    private func insertCoffee(_ name: String, amountLeft: Double = 100) -> Coffee {
        let coffee = Coffee(
            name: name, roaster: "Roaster", roastCategory: "medium", amount: 250, amountLeft: amountLeft,
            lastRefill: now, brews: [], recipes: [], totalBrews: 0, brewsSinceRefill: 0,
            roastDate: now, rating: 3, notes: ""
        )
        context.insert(coffee)
        return coffee
    }

    private func insertBrew(of coffee: Coffee, daysAgo days: Double, rating: BrewRating = .thumbsUp, taste: BrewTaste = .balanced) {
        let brew = Brew(date: daysAgo(days), beanAge: nil, amountCoffee: 20, grindSetting: 30, temperature: 99,
                        extractionTime: 30, taste: taste.rawValue, output: 36, rating: rating)
        context.insert(brew)
        brew.coffee = coffee
    }

    private func insertRecipe(for coffee: Coffee, temperature: Int = 93, grindSetting: Double = 12,
                              grinder: Equipment? = nil, lastUsedDaysAgo days: Double) {
        let recipe = Recipe(temperature: temperature, grindSetting: grindSetting, extractionTime: 28, input: 17.5,
                            output: 40, lastUsed: daysAgo(days))
        context.insert(recipe)
        recipe.coffee = coffee
        recipe.grinder = grinder
    }

    @Test func `the coffee brewed last is brewed next`() throws {
        let older = insertCoffee("Older")
        insertBrew(of: older, daysAgo: 2)
        insertBrew(of: older, daysAgo: 12)
        let latest = insertCoffee("Latest")
        insertBrew(of: latest, daysAgo: 9)
        insertBrew(of: latest, daysAgo: 1)
        insertCoffee("Never brewed")
        try context.save()

        #expect(try NextBrew(in: context)?.coffeeName == "Latest")
        #expect(try NextBrew.coffee(in: context) == latest)
    }

    @Test func `a coffee that is used up is skipped`() throws {
        let withBeans = insertCoffee("With beans")
        insertBrew(of: withBeans, daysAgo: 2)
        insertBrew(of: insertCoffee("Used up", amountLeft: 0), daysAgo: 1)
        try context.save()

        #expect(try NextBrew(in: context)?.coffeeName == "With beans")
        #expect(try NextBrew.coffee(in: context) == withBeans)
    }

    @Test func `there is no next brew before the first one`() throws {
        insertRecipe(for: insertCoffee("Never brewed"), lastUsedDaysAgo: 0)
        try context.save()

        #expect(try NextBrew(in: context) == nil)
        #expect(try NextBrew.coffee(in: context) == nil)
    }

    @Test func `the parameters are those the brew form starts with`() throws {
        let coffee = insertCoffee("Coffee")
        insertBrew(of: coffee, daysAgo: 1)
        insertRecipe(for: coffee, temperature: 88, grindSetting: 9, lastUsedDaysAgo: 5)
        insertRecipe(for: coffee, temperature: 91, grindSetting: 14, lastUsedDaysAgo: 1)
        insertRecipe(for: coffee, temperature: 96, grindSetting: 20, lastUsedDaysAgo: 3)
        try context.save()

        let parameters = try #require(try NextBrew(in: context)?.parameters)
        let draft = BrewDraft(recipe: coffee.lastUsedRecipe)

        #expect(parameters == NextBrew.Parameters(amountCoffee: 17.5, grindSetting: 14, grindFractionDigits: 0, temperature: 91))
        #expect(parameters.amountCoffee == draft.amountCoffee)
        #expect(parameters.grindSetting == draft.grindSetting)
        #expect(parameters.temperature == draft.temperature)
    }

    @Test func `the grind setting of a stepless grinder keeps its decimal`() throws {
        let grinder = Equipment(name: "Grinder", brand: "Brand", type: EquipmentType.grinder.rawValue, notes: "",
                                grinderOptions: GrinderOptions(isStepless: true, startingPoint: 7))
        context.insert(grinder)
        let coffee = insertCoffee("Coffee")
        insertBrew(of: coffee, daysAgo: 1)
        insertRecipe(for: coffee, grindSetting: 7.4, grinder: grinder, lastUsedDaysAgo: 1)
        try context.save()

        let parameters = try #require(try NextBrew(in: context)?.parameters)
        #expect(parameters.grindSetting == 7.4)
        #expect(parameters.grindFractionDigits == 1)
    }

    @Test func `the last shot is the latest one of the coffee`() throws {
        let coffee = insertCoffee("Coffee")
        insertBrew(of: coffee, daysAgo: 4, rating: .thumbsUp, taste: .balanced)
        insertBrew(of: coffee, daysAgo: 2, rating: .thumbsDown, taste: .bitter)
        insertBrew(of: insertCoffee("Used up", amountLeft: 0), daysAgo: 1, rating: .thumbsUp, taste: .sour)
        try context.save()

        #expect(try NextBrew(in: context)?.lastShot
            == NextBrew.LastShot(date: daysAgo(2), rating: .thumbsDown, taste: .bitter))
    }

    @Test func `a coffee without a recipe has a last shot but no parameters`() throws {
        insertBrew(of: insertCoffee("Coffee"), daysAgo: 1)
        try context.save()

        let nextBrew = try #require(try NextBrew(in: context))
        #expect(nextBrew.parameters == nil)
        #expect(nextBrew.lastShot.date == daysAgo(1))
    }
}
