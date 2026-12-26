//
//  BrewStatisticsTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import coffee_journey


@MainActor
struct BrewStatisticsTests {

    // Keeps the in-memory store alive for the duration of a test.
    private let context = ModelContext(ContainerFactory.createInMemory())

    // A fixed calendar keeps weekdays and buckets independent of the machine running the tests.
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        calendar.firstWeekday = 2
        return calendar
    }()

    /// Thursday, 24 December 2026, 10:00 UTC.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 10)) ?? .distantPast
    }

    private var today: Date { calendar.startOfDay(for: now) }

    private func date(daysAgo: Int, hour: Int = 8) -> Date {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
        return calendar.date(byAdding: .hour, value: hour, to: day) ?? day
    }

    @discardableResult
    private func makeBrew(daysAgo: Int, hour: Int = 8, coffee: Coffee? = nil, recipe: Recipe? = nil,
                          amount: Double = 18, output: Double = 36, extractionTime: Int = 30,
                          taste: Int = 3, rating: BrewRating = .thumbsUp) -> Brew {
        let brew = Brew(date: date(daysAgo: daysAgo, hour: hour), beanAge: nil, amountCoffee: amount,
                        grindSetting: 10, temperature: 94, extractionTime: extractionTime, taste: taste,
                        output: output, rating: rating)
        context.insert(brew)
        brew.coffee = coffee
        brew.recipe = recipe
        return brew
    }

    private func makeRefill(daysAgo: Int, amount: Double) -> Refill {
        let refill = Refill(amount: amount, roastDate: date(daysAgo: daysAgo + 7), date: date(daysAgo: daysAgo))
        context.insert(refill)
        return refill
    }

    private func makeCoffee(name: String, roaster: String = "Roaster", roast: RoastCategory = .medium) -> Coffee {
        let coffee = Coffee(name: name, roaster: roaster, roastCategory: roast.rawValue, amount: 250, amountLeft: 250,
                            lastRefill: now, brews: [], recipes: [], totalBrews: 0, brewsSinceRefill: 0,
                            roastDate: now, rating: 0, notes: "")
        context.insert(coffee)
        return coffee
    }

    private func makeEquipment(name: String, type: EquipmentType) -> Equipment {
        let equipment = Equipment(name: name, brand: "Brand", type: type.rawValue, notes: "")
        context.insert(equipment)
        return equipment
    }

    private func makeRecipe(coffee: Coffee, brewer: Equipment?, grinder: Equipment?) -> Recipe {
        let recipe = Recipe(minTemperature: 92, maxTemperature: 94, minGrindSetting: 9, maxGrindSetting: 11,
                            minExtractionTime: 28, maxExtractionTime: 32, minBeans: 18, maxBeans: 18,
                            minOutput: 36, maxOutput: 36, brewer: brewer, grinder: grinder)
        context.insert(recipe)
        recipe.coffee = coffee
        return recipe
    }

    private func statistics(_ brews: [Brew], refills: [Refill] = [], period: StatsPeriod = .month) -> BrewStatistics {
        BrewStatistics(brews: brews, refills: refills, period: period, now: now, calendar: calendar)
    }

    // MARK: Period

    @Test func weekCoversTheLastSevenDaysIncludingToday() {
        let brews = [makeBrew(daysAgo: 0), makeBrew(daysAgo: 6), makeBrew(daysAgo: 7)]

        let stats = statistics(brews, period: .week)

        #expect(stats.brewCount == 2)
        #expect(stats.interval.start == date(daysAgo: 6, hour: 0))
        #expect(stats.interval.end == date(daysAgo: -1, hour: 0))
    }

    @Test func yearCoversTheCurrentMonthAndTheElevenBefore() {
        // 1 January 2026 is 357 days before 24 December 2026.
        let brews = [makeBrew(daysAgo: 357), makeBrew(daysAgo: 358)]

        let stats = statistics(brews, period: .year)

        #expect(stats.brewCount == 1)
        #expect(stats.interval.start == date(daysAgo: 357, hour: 0))
        #expect(stats.consumption.buckets.count == 12)
        #expect(stats.consumption.buckets.first?.start == date(daysAgo: 357, hour: 0))
    }

    @Test func allStartsOnTheDayOfTheEarliestBrewOrRefill() {
        let brews = [makeBrew(daysAgo: 100)]
        let refills = [makeRefill(daysAgo: 120, amount: 250)]

        let stats = statistics(brews, refills: refills, period: .all)

        #expect(stats.brewCount == 1)
        #expect(stats.interval.start == date(daysAgo: 120, hour: 0))
    }

    // MARK: Rhythm

    @Test func countsBrewsPerDayFromTheFirstBrew() {
        // The period is 30 days, but the first brew was only three days ago.
        let brews = [makeBrew(daysAgo: 2), makeBrew(daysAgo: 2, hour: 14), makeBrew(daysAgo: 0)]

        let stats = statistics(brews)

        #expect(stats.rhythm.brewsPerDay == 1)
    }

    @Test func ordersWeekdaysByTheCalendarsFirstWeekday() {
        // Today is a Thursday (weekday 5).
        let brews = [makeBrew(daysAgo: 0), makeBrew(daysAgo: 7), makeBrew(daysAgo: 1)]

        let stats = statistics(brews)

        #expect(stats.rhythm.byWeekday.map(\.weekday) == [2, 3, 4, 5, 6, 7, 1])
        #expect(stats.rhythm.byWeekday.map(\.count) == [0, 0, 1, 2, 0, 0, 0])
    }

    @Test func countsBrewsPerHour() {
        let brews = [makeBrew(daysAgo: 0, hour: 7), makeBrew(daysAgo: 1, hour: 7), makeBrew(daysAgo: 1, hour: 15)]

        let stats = statistics(brews)

        #expect(stats.rhythm.byHour.count == 24)
        #expect(stats.rhythm.byHour[7].count == 2)
        #expect(stats.rhythm.byHour[15].count == 1)
        #expect(stats.rhythm.byHour.map(\.count).reduce(0, +) == 3)
    }

    @Test func ranksBusiestDaysByCountThenRecency() {
        let brews = [
            makeBrew(daysAgo: 5), makeBrew(daysAgo: 5, hour: 12), makeBrew(daysAgo: 5, hour: 16),
            makeBrew(daysAgo: 8), makeBrew(daysAgo: 8, hour: 12),
            makeBrew(daysAgo: 3), makeBrew(daysAgo: 3, hour: 12),
            makeBrew(daysAgo: 1)
        ]

        let stats = statistics(brews)

        #expect(stats.rhythm.busiestDays == [
            .init(day: date(daysAgo: 5, hour: 0), count: 3),
            .init(day: date(daysAgo: 3, hour: 0), count: 2),
            .init(day: date(daysAgo: 8, hour: 0), count: 2)
        ])
    }

    @Test func findsThePeakHourAndPrefersTheEarlierOneOnATie() {
        let brews = [makeBrew(daysAgo: 0, hour: 15), makeBrew(daysAgo: 1, hour: 15),
                     makeBrew(daysAgo: 2, hour: 7), makeBrew(daysAgo: 3, hour: 7), makeBrew(daysAgo: 4, hour: 12)]

        #expect(statistics(brews).rhythm.peakHour == 7)
    }

    // MARK: Consumption

    @Test func sumsGramsBrewedAndBoughtPerDayForAWeek() {
        let first = makeCoffee(name: "First")
        let second = makeCoffee(name: "Second")
        let brews = [makeBrew(daysAgo: 0, coffee: first, amount: 18), makeBrew(daysAgo: 0, hour: 12, coffee: second, amount: 20),
                     makeBrew(daysAgo: 3, coffee: first, amount: 17)]
        let refills = [makeRefill(daysAgo: 3, amount: 250), makeRefill(daysAgo: 10, amount: 1000)]

        let stats = statistics(brews, refills: refills, period: .week)

        #expect(stats.consumption.gramsBrewed == 55)
        #expect(stats.consumption.gramsBought == 250)
        #expect(stats.consumption.coffees.count == 2)
        #expect(stats.consumption.averageDose == 55.0 / 3)
        #expect(stats.consumption.buckets.count == 7)
        #expect(stats.consumption.buckets.map(\.gramsBrewed) == [0, 0, 0, 17, 0, 0, 38])
        #expect(stats.consumption.buckets.map(\.gramsBought) == [0, 0, 0, 250, 0, 0, 0])
    }

    @Test func listsBrewedCoffeesByBeansThenRecency() {
        let light = makeCoffee(name: "Light")
        let dark = makeCoffee(name: "Dark")
        let decaf = makeCoffee(name: "Decaf")
        let brews = [makeBrew(daysAgo: 1, coffee: light, amount: 18), makeBrew(daysAgo: 2, coffee: light, amount: 18),
                     makeBrew(daysAgo: 1, coffee: dark, amount: 20), makeBrew(daysAgo: 0, coffee: decaf, amount: 20),
                     makeBrew(daysAgo: 0, hour: 12, amount: 30)]

        let coffees = statistics(brews, period: .week).consumption.coffees

        // Decaf ties Dark on beans but was brewed more recently. The brew without a coffee is left out.
        #expect(coffees.map(\.coffee.name) == ["Light", "Decaf", "Dark"])
        #expect(coffees.map(\.gramsBrewed) == [36, 20, 20])
        #expect(coffees.map(\.brewCount) == [2, 1, 1])
    }

    @Test func groupsAMonthIntoWeeksStartingOnTheFirstWeekday() {
        // 30 days ago is Wednesday, 25 November. The period starts with that week, on Monday, 23 November.
        let stats = statistics([makeBrew(daysAgo: 32), makeBrew(daysAgo: 31), makeBrew(daysAgo: 0)])

        #expect(stats.brewCount == 2)
        #expect(stats.interval.start == date(daysAgo: 31, hour: 0))
        #expect(stats.consumption.buckets.first?.gramsBrewed == 18)
        #expect(stats.consumption.buckets.first?.start == date(daysAgo: 31, hour: 0))
        #expect(stats.consumption.buckets.last?.start == date(daysAgo: 3, hour: 0))
        #expect(stats.consumption.buckets.count == 5)
    }

    // MARK: Quality

    @Test func ratesBrewsOverallAndPerBucket() {
        let brews = [makeBrew(daysAgo: 0), makeBrew(daysAgo: 0, hour: 12, rating: .thumbsDown),
                     makeBrew(daysAgo: 4, rating: .thumbsDown), makeBrew(daysAgo: 4, hour: 12, rating: .thumbsDown)]

        let stats = statistics(brews, period: .week)

        #expect(stats.quality.thumbsUpRate == 0.25)
        // Days without brews have no rate.
        #expect(stats.quality.rateBuckets == [
            .init(start: date(daysAgo: 4, hour: 0), thumbsUpRate: 0, brewCount: 2),
            .init(start: today, thumbsUpRate: 0.5, brewCount: 2)
        ])
    }

    @Test func groupsTastesBySideOfBalanced() {
        let brews = [1, 2, 2, 3, 3, 3, 4, 5].enumerated().map { makeBrew(daysAgo: $0.offset, taste: $0.element) }

        let balance = statistics(brews).quality.tasteBalance

        #expect(balance == .init(sourSide: 3, balanced: 3, bitterSide: 2))
        #expect(balance.total == 8)
    }

    @Test func averagesRatioAndExtractionTime() {
        let brews = [makeBrew(daysAgo: 0, amount: 18, output: 36, extractionTime: 28),
                     makeBrew(daysAgo: 1, amount: 20, output: 50, extractionTime: 32)]

        let stats = statistics(brews)

        #expect(stats.quality.averageRatio == 2.25)
        #expect(stats.quality.averageExtractionTime == 30)
    }

    @Test func leavesBrewsWithoutATimeOutOfTheAverageTime() {
        let timed = [makeBrew(daysAgo: 0, extractionTime: 28), makeBrew(daysAgo: 1, extractionTime: 32),
                     makeBrew(daysAgo: 2, extractionTime: 0)]
        let untimed = [makeBrew(daysAgo: 3, extractionTime: 0)]

        #expect(statistics(timed).quality.averageExtractionTime == 30)
        #expect(statistics(untimed).quality.averageExtractionTime == nil)
    }

    // MARK: Favorites

    @Test func picksTheMostBrewedCoffeeRoasterAndRoast() {
        let ethiopia = makeCoffee(name: "Ethiopia", roaster: "Light House", roast: .light)
        let brazil = makeCoffee(name: "Brazil", roaster: "Dark Matter", roast: .dark)
        let kenya = makeCoffee(name: "Kenya", roaster: "Light House", roast: .light)
        let brews = [makeBrew(daysAgo: 1, coffee: ethiopia), makeBrew(daysAgo: 2, coffee: ethiopia),
                     makeBrew(daysAgo: 1, coffee: brazil), makeBrew(daysAgo: 2, coffee: brazil), makeBrew(daysAgo: 3, coffee: brazil),
                     makeBrew(daysAgo: 4, coffee: kenya), makeBrew(daysAgo: 5, coffee: kenya)]

        let favorites = statistics(brews).favorites

        #expect(favorites.coffee?.subject == brazil)
        #expect(favorites.coffee?.brewCount == 3)
        #expect(favorites.roaster?.subject == "Light House")
        #expect(favorites.roaster?.brewCount == 4)
        #expect(favorites.roast?.subject == .light)
    }

    @Test func breaksTiesByTheMostRecentBrew() {
        let older = makeCoffee(name: "Older")
        let newer = makeCoffee(name: "Newer")
        let brews = [makeBrew(daysAgo: 5, coffee: older), makeBrew(daysAgo: 4, coffee: older),
                     makeBrew(daysAgo: 3, coffee: newer), makeBrew(daysAgo: 0, coffee: newer)]

        #expect(statistics(brews).favorites.coffee?.subject == newer)
    }

    @Test func groupsTheEquipmentPairAcrossCoffees() {
        let machine = makeEquipment(name: "Machine", type: .machine)
        let grinder = makeEquipment(name: "Grinder", type: .grinder)
        let otherGrinder = makeEquipment(name: "Other Grinder", type: .grinder)
        let first = makeCoffee(name: "First")
        let second = makeCoffee(name: "Second")
        let firstRecipe = makeRecipe(coffee: first, brewer: machine, grinder: grinder)
        let secondRecipe = makeRecipe(coffee: second, brewer: machine, grinder: grinder)
        let otherRecipe = makeRecipe(coffee: first, brewer: machine, grinder: otherGrinder)
        let brews = [makeBrew(daysAgo: 3, coffee: first, recipe: firstRecipe), makeBrew(daysAgo: 1, coffee: second, recipe: secondRecipe),
                     makeBrew(daysAgo: 2, coffee: first, recipe: otherRecipe), makeBrew(daysAgo: 0, coffee: first, recipe: otherRecipe),
                     makeBrew(daysAgo: 0, hour: 12, coffee: second, recipe: secondRecipe)]

        let pair = statistics(brews).favorites.equipmentPair

        #expect(pair?.brewCount == 3)
        #expect(pair?.subject == secondRecipe)
    }

    @Test func leavesOutRecipesWithoutEquipment() {
        let coffee = makeCoffee(name: "Coffee")
        let recipe = makeRecipe(coffee: coffee, brewer: nil, grinder: nil)

        let stats = statistics([makeBrew(daysAgo: 0, coffee: coffee, recipe: recipe)])

        #expect(stats.favorites.equipmentPair == nil)
    }

    @Test func picksTheBestCoffeeOnlyWithEnoughBrews() {
        let regular = makeCoffee(name: "Regular")
        let rare = makeCoffee(name: "Rare")
        let regularBrews = (0..<5).map { makeBrew(daysAgo: $0, coffee: regular, rating: $0 == 0 ? .thumbsDown : .thumbsUp) }
        let rareBrews = (0..<4).map { makeBrew(daysAgo: $0, hour: 12, coffee: rare) }

        let best = statistics(regularBrews + rareBrews).favorites.bestCoffee

        #expect(best?.coffee == regular)
        #expect(best?.thumbsUpRate == 0.8)
        #expect(best?.brewCount == 5)
    }

    @Test func breaksATieForTheBestCoffeeByTheMostRecentBrew() {
        let older = makeCoffee(name: "Older")
        let newer = makeCoffee(name: "Newer")
        // Both have 5 of 5 thumbs up. Newer was brewed last, at noon today.
        let olderBrews = (0..<5).map { makeBrew(daysAgo: $0, coffee: older) }
        let newerBrews = (0..<5).map { makeBrew(daysAgo: $0, hour: 12, coffee: newer) }

        let best = statistics(olderBrews + newerBrews).favorites.bestCoffee

        #expect(best?.coffee == newer)
    }

    // MARK: Empty

    @Test func handlesAPeriodWithoutBrews() {
        let stats = statistics([makeBrew(daysAgo: 40)])

        #expect(stats.brewCount == 0)
        #expect(stats.rhythm.brewsPerDay == 0)
        #expect(stats.rhythm.busiestDays.isEmpty)
        #expect(stats.rhythm.peakHour == nil)
        #expect(stats.consumption.averageDose == nil)
        #expect(stats.quality.thumbsUpRate == nil)
        #expect(stats.quality.averageRatio == nil)
        #expect(stats.quality.rateBuckets.isEmpty)
        #expect(stats.favorites.coffee == nil)
        #expect(stats.favorites.bestCoffee == nil)
    }
}
