//
//  EquipmentStatisticsTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import CoffeeCore


struct EquipmentStatisticsTests {

    // Keeps the in-memory store alive for the duration of a test.
    private let context = ModelContext(ContainerFactory.createInMemory())

    // A fixed calendar keeps the months independent of the machine running the tests.
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    /// Thursday, 24 December 2026, 10:00 UTC.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 10)) ?? .distantPast
    }

    private func date(daysAgo: Int, hour: Int = 8) -> Date {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: now)) ?? now
        return calendar.date(byAdding: .hour, value: hour, to: day) ?? day
    }

    private func makeEquipment(_ type: EquipmentType) -> Equipment {
        let equipment = Equipment(name: "Equipment", brand: "", type: type.rawValue, notes: "")
        context.insert(equipment)
        return equipment
    }

    private func makeCoffee(_ name: String = "Coffee") -> Coffee {
        let coffee = Coffee(name: name, roaster: "", roastCategory: RoastCategory.medium.rawValue, amount: 250,
                            amountLeft: 250, lastRefill: now, brews: [], recipes: [], totalBrews: 0,
                            brewsSinceRefill: 0, roastDate: now, rating: 0, notes: "")
        context.insert(coffee)
        return coffee
    }

    private func makeRecipe(coffee: Coffee, brewer: Equipment? = nil, grinder: Equipment? = nil) -> Recipe {
        let recipe = Recipe(minTemperature: 92, maxTemperature: 94, minGrindSetting: 9, maxGrindSetting: 11,
                            minExtractionTime: 28, maxExtractionTime: 32, minBeans: 18, maxBeans: 18,
                            minOutput: 36, maxOutput: 36, brewer: brewer, grinder: grinder)
        context.insert(recipe)
        recipe.coffee = coffee
        return recipe
    }

    private func addBrew(to recipe: Recipe, daysAgo: Int, amount: Double = 18, grind: Double = 10,
                         rating: BrewRating = .thumbsUp) {
        let brew = Brew(date: date(daysAgo: daysAgo), beanAge: nil, amountCoffee: amount, grindSetting: grind,
                        temperature: 94, extractionTime: 30, taste: 3, output: 36, rating: rating)
        context.insert(brew)
        brew.coffee = recipe.coffee
        brew.recipe = recipe
    }

    private func addMaintenances(to equipment: Equipment, daysAgo: [Int]) {
        let template = MaintenanceTemplate(title: "", equipment: equipment, steps: [])
        context.insert(template)
        for days in daysAgo {
            context.insert(MaintenanceInstance(template: template, completedAt: date(daysAgo: days),
                                               completedSteps: ["Clean"], uncompletedSteps: ["Replace O Ring"]))
        }
        equipment.lastMaintenance = daysAgo.min().map { date(daysAgo: $0) }
    }

    private func statistics(_ equipment: Equipment) -> EquipmentStatistics {
        EquipmentStatistics(equipment: equipment, now: now, calendar: calendar)
    }

    // MARK: Brews

    @Test func `equipment without brews has no brew figures`() {
        let stats = statistics(makeEquipment(.kettle))

        #expect(stats.brews == nil)
        #expect(stats.grindSettings.isEmpty)
        #expect(stats.maintenance.entries.isEmpty)
        #expect(stats.maintenance.sinceLast == nil)
    }

    @Test func `brew figures cover all recipes of the equipment and no others`() throws {
        let machine = makeEquipment(.machine)
        let first = makeRecipe(coffee: makeCoffee("A"), brewer: machine)
        let second = makeRecipe(coffee: makeCoffee("B"), brewer: machine)
        let other = makeRecipe(coffee: makeCoffee("C"), brewer: makeEquipment(.machine))
        addBrew(to: first, daysAgo: 30, amount: 18)
        addBrew(to: first, daysAgo: 20, amount: 18, rating: .thumbsDown)
        addBrew(to: second, daysAgo: 10, amount: 20)
        addBrew(to: second, daysAgo: 2, amount: 20)
        addBrew(to: other, daysAgo: 1)

        let brews = try #require(statistics(machine).brews)

        #expect(brews.thumbsUpRate == 0.75)
        #expect(brews.gramsBrewed == 76)
        #expect(brews.coffeeCount == 2)
        #expect(brews.firstUse == date(daysAgo: 30))
        #expect(brews.lastUse == date(daysAgo: 2))
    }

    @Test func `a recipe linked twice to the same equipment counts once`() {
        let machine = makeEquipment(.machine)
        addBrew(to: makeRecipe(coffee: makeCoffee(), brewer: machine, grinder: machine), daysAgo: 1)

        #expect(statistics(machine).brews?.gramsBrewed == 18)
    }

    @Test func `monthly uses cover twelve months including empty ones`() {
        let machine = makeEquipment(.machine)
        let recipe = makeRecipe(coffee: makeCoffee(), brewer: machine)
        // 1 January 2026 is 357 days before 24 December 2026.
        for days in [0, 23, 24, 357, 358] { addBrew(to: recipe, daysAgo: days) }

        let months = statistics(machine).monthlyUses

        #expect(months.map(\.count) == [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2])
        #expect(months.first?.start == date(daysAgo: 357, hour: 0))
    }

    // MARK: Maintenance

    @Test func `maintenances are listed newest first with the uses since the previous one`() {
        let machine = makeEquipment(.machine)
        let recipe = makeRecipe(coffee: makeCoffee(), brewer: machine)
        addMaintenances(to: machine, daysAgo: [40, 10, 30])
        for days in [50, 35, 20, 19, 5] { addBrew(to: recipe, daysAgo: days) }

        let maintenance = statistics(machine).maintenance

        #expect(maintenance.entries.map(\.date) == [10, 30, 40].map { date(daysAgo: $0) })
        #expect(maintenance.entries.map(\.sincePrevious) == [2, 1, nil])
        #expect(maintenance.entries.first?.completedSteps == ["Clean"])
    }

    @Test func `equipment whose uses aren't counted measures maintenances in days`() {
        let kettle = makeEquipment(.kettle)
        addMaintenances(to: kettle, daysAgo: [40, 10, 30])

        let maintenance = statistics(kettle).maintenance

        #expect(maintenance.entries.map(\.sincePrevious) == [20, 10, nil])
        #expect(maintenance.sinceLast == 10)
    }

    @Test func `the uses since the last maintenance come from the counter`() {
        let machine = makeEquipment(.machine)
        addMaintenances(to: machine, daysAgo: [10])
        machine.usesSinceLastMaintenance = 7

        #expect(statistics(machine).maintenance.sinceLast == 7)
    }

    @Test func `a brew at the time of a maintenance counts as after it`() {
        let machine = makeEquipment(.machine)
        let recipe = makeRecipe(coffee: makeCoffee(), brewer: machine)
        addMaintenances(to: machine, daysAgo: [20, 10])
        // Two at the time of the first maintenance and one at the time of the second.
        for days in [20, 20, 10] { addBrew(to: recipe, daysAgo: days) }

        #expect(statistics(machine).maintenance.entries.first?.sincePrevious == 2)
    }

    @Test func `one maintenance is not enough for a usual interval`() {
        let machine = makeEquipment(.machine)
        addBrew(to: makeRecipe(coffee: makeCoffee(), brewer: machine), daysAgo: 20)
        addMaintenances(to: machine, daysAgo: [10])

        #expect(statistics(machine).maintenance.typical == nil)
    }

    @Test func `the usual interval is the median and ignores empty gaps`() {
        let machine = makeEquipment(.machine)
        let recipe = makeRecipe(coffee: makeCoffee(), brewer: machine)
        // Gaps with 9, 1, 0 and 2 uses.
        addMaintenances(to: machine, daysAgo: [100, 40, 30, 30, 10])
        for days in 60..<69 { addBrew(to: recipe, daysAgo: days) }
        for days in [35, 25, 20] { addBrew(to: recipe, daysAgo: days) }

        #expect(statistics(machine).maintenance.typical == 2)
    }

    @Test func `the usual interval lies between the middle two of an even number of gaps`() {
        let kettle = makeEquipment(.kettle)
        addMaintenances(to: kettle, daysAgo: [40, 30, 10])

        #expect(statistics(kettle).maintenance.typical == 15)
    }

    // MARK: Grind settings

    @Test func `the good range covers only thumbs-up brews while the latest setting is from any brew`() throws {
        let grinder = makeEquipment(.grinder)
        let recipe = makeRecipe(coffee: makeCoffee(), grinder: grinder)
        addBrew(to: recipe, daysAgo: 4, grind: 10)
        addBrew(to: recipe, daysAgo: 3, grind: 9)
        addBrew(to: recipe, daysAgo: 1, grind: 14, rating: .thumbsDown)
        addBrew(to: recipe, daysAgo: 2, grind: 7, rating: .thumbsDown)

        let settings = try #require(statistics(grinder).grindSettings.first)

        #expect(settings.goodRange == 9...10)
        #expect(settings.latest == 14)
        #expect(settings.recentBrewCount == 4)
    }

    @Test func `a coffee without a thumbs-up brew has no good range`() throws {
        let grinder = makeEquipment(.grinder)
        addBrew(to: makeRecipe(coffee: makeCoffee(), grinder: grinder), daysAgo: 1, rating: .thumbsDown)

        let settings = try #require(statistics(grinder).grindSettings.first)

        #expect(settings.goodRange == nil)
    }

    @Test func `the most brewed coffee comes first in the grind settings and a tie goes to the latest`() {
        let grinder = makeEquipment(.grinder)
        for (name, days) in [("Old", [30]), ("New", [1]), ("Most Brewed", [50, 40]), ("Middle", [10])] {
            let recipe = makeRecipe(coffee: makeCoffee(name), grinder: grinder)
            for day in days { addBrew(to: recipe, daysAgo: day) }
        }

        #expect(statistics(grinder).grindSettings.map(\.coffee.name) == ["Most Brewed", "New", "Middle", "Old"])
    }

    @Test func `the grind settings leave out all but the five most brewed coffees`() {
        let grinder = makeEquipment(.grinder)
        for brewCount in 1...7 {
            let recipe = makeRecipe(coffee: makeCoffee("\(brewCount)"), grinder: grinder)
            for day in 0..<brewCount { addBrew(to: recipe, daysAgo: day) }
        }

        #expect(statistics(grinder).grindSettings.map(\.coffee.name) == ["7", "6", "5", "4", "3"])
    }

    @Test func `only brews of the last six months decide which coffees have grind settings`() {
        let grinder = makeEquipment(.grinder)
        // 24 June 2026, six months ago, is 183 days before 24 December 2026.
        for (name, days) in [("Former Favorite", [300, 299, 298, 20]), ("New", [2, 1]), ("Edge", [183]), ("Old", [184])] {
            let recipe = makeRecipe(coffee: makeCoffee(name), grinder: grinder)
            for day in days { addBrew(to: recipe, daysAgo: day) }
        }

        let settings = statistics(grinder).grindSettings

        #expect(settings.map(\.coffee.name) == ["New", "Former Favorite", "Edge"])
        #expect(settings.map(\.recentBrewCount) == [2, 1, 1])
    }

    @Test func `the good range of a recently brewed coffee covers its older brews too`() throws {
        let grinder = makeEquipment(.grinder)
        let recipe = makeRecipe(coffee: makeCoffee(), grinder: grinder)
        addBrew(to: recipe, daysAgo: 300, grind: 8)
        addBrew(to: recipe, daysAgo: 1, grind: 10)

        let settings = try #require(statistics(grinder).grindSettings.first)

        #expect(settings.goodRange == 8...10)
    }

    @Test func `only grinders have grind settings`() {
        let machine = makeEquipment(.machine)
        addBrew(to: makeRecipe(coffee: makeCoffee(), brewer: machine), daysAgo: 1)

        #expect(statistics(machine).grindSettings.isEmpty)
    }

    @Test(arguments: [(EquipmentType.machine, true), (.grinder, true), (.kettle, false), (.milkFrother, false)])
    func `only machines and grinders count uses`(type: EquipmentType, countsUses: Bool) {
        #expect(makeEquipment(type).countsUses == countsUses)
    }
}
