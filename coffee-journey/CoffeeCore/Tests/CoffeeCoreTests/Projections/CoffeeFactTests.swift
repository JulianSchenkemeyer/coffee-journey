//
//  CoffeeFactTests.swift
//  coffee-journey
//

import Foundation
import SwiftData
import Testing
@testable import CoffeeCore


struct CoffeeFactTests {

    private let context = ModelContext(ContainerFactory.createInMemory())

    private let calendar = Self.calendar(in: .gmt)

    private static func calendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        return calendar
    }

    /// Thursday, 24 December 2026, 10:00 UTC.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 10)) ?? .distantPast
    }

    private func date(daysAgo: Int, hour: Int = 8) -> Date {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: now)) ?? now
        return calendar.date(byAdding: .hour, value: hour, to: day) ?? day
    }

    private func insertCoffee(_ name: String, roaster: String = "Roaster") -> Coffee {
        let coffee = Coffee(name: name, roaster: roaster, roastCategory: "dark", amount: 250, amountLeft: 250,
                            lastRefill: now, brews: [], recipes: [], totalBrews: 0, brewsSinceRefill: 0,
                            roastDate: now, rating: 0, notes: "")
        context.insert(coffee)
        return coffee
    }

    private func insertBrews(_ count: Int = 1, of coffee: Coffee? = nil, daysAgo: Int, hour: Int = 8, amount: Double = 18) {
        for _ in 0..<count {
            let brew = Brew(date: date(daysAgo: daysAgo, hour: hour), beanAge: nil, amountCoffee: amount, grindSetting: 10,
                            temperature: 94, extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp)
            context.insert(brew)
            brew.coffee = coffee
        }
    }

    /// Enough data for every fact, with other winners in the month than in the year.
    private func insertBrewsForEveryFact() throws {
        let recent = insertCoffee("Recent", roaster: "Small")
        let classic = insertCoffee("Classic", roaster: "Big")
        insertBrews(3, of: recent, daysAgo: 1, hour: 9)
        insertBrews(1, of: classic, daysAgo: 2, hour: 7)
        insertBrews(5, of: classic, daysAgo: 100, hour: 15, amount: 20)
        insertBrews(2, of: classic, daysAgo: 500)
        try context.save()
    }

    private func factOfDay(_ date: Date) throws -> CoffeeFact? {
        try CoffeeFact.ofDay(date, in: context, calendar: calendar)
    }

    private func fact(_ kind: CoffeeFact.Kind) throws -> CoffeeFact? {
        try CoffeeFact(kind, on: now, in: context, calendar: calendar)
    }

    /// How often each kind is chosen on this many days, if only these kinds have enough data.
    private func chosenCounts(among available: [CoffeeFact.Kind], days: Int) -> [CoffeeFact.Kind: Int] {
        // The value tells the kinds apart.
        let facts = Dictionary(uniqueKeysWithValues: available.enumerated().map { ($1, CoffeeFact.brews($0)) })
        let chosen = (0..<days).compactMap { day in
            CoffeeFact.firstAvailable(on: date(daysAgo: day), calendar: calendar) { facts[$0] }
        }
        return facts.mapValues { fact in chosen.count { $0 == fact } }
    }

    // MARK: Values

    /// The values of `insertBrewsForEveryFact`.
    private var expectedFacts: [CoffeeFact.Kind: CoffeeFact] {
        [
            .brews: .brews(4),
            .favoriteCoffee: .favoriteCoffee("Recent", brewCount: 3),
            .peakHour: .peakHour(9),
            .differentCoffees: .differentCoffees(2),
            .beansUsed: .beansUsed(grams: 172),
            .favoriteRoaster: .favoriteRoaster("Big", brewCount: 6),
            .busiestDay: .busiestDay(date(daysAgo: 100, hour: 0), brewCount: 5),
            .allBrews: .allBrews(11)
        ]
    }

    @Test(arguments: CoffeeFact.Kind.allCases)
    func `each fact has the value of its time span`(_ kind: CoffeeFact.Kind) throws {
        try insertBrewsForEveryFact()

        #expect(try fact(kind) == expectedFacts[kind])
    }

    @Test func `brews after the day don't count`() throws {
        insertBrews(4, daysAgo: 0, hour: 23)
        insertBrews(3, daysAgo: -1, hour: 0)
        try context.save()

        #expect(try fact(.allBrews) == .allBrews(4))
        #expect(try fact(.brews) == .brews(4))
    }

    // MARK: Too little data

    @Test func `two brews are too few for a fact`() throws {
        insertBrews(2, of: insertCoffee("Coffee"), daysAgo: 1)

        for kind in CoffeeFact.Kind.allCases {
            #expect(try fact(kind) == nil, "\(kind)")
        }
    }

    @Test func `a winner with two brews is left out, however many there are in total`() throws {
        for day in 1...4 {
            insertBrews(2, of: insertCoffee("Coffee \(day)", roaster: "Roaster \(day)"), daysAgo: day, hour: day)
        }

        #expect(try fact(.brews) == .brews(8))
        for kind in [CoffeeFact.Kind.favoriteCoffee, .favoriteRoaster, .peakHour, .busiestDay] {
            #expect(try fact(kind) == nil, "\(kind)")
        }
    }

    @Test func `a single coffee is not worth counting`() throws {
        insertBrews(5, of: insertCoffee("Coffee"), daysAgo: 1)

        #expect(try fact(.differentCoffees) == nil)
    }

    @Test func `brews without an amount use no beans`() throws {
        insertBrews(5, daysAgo: 1, amount: 0)

        #expect(try fact(.beansUsed) == nil)
    }

    @Test func `there is no fact without brews`() throws {
        #expect(try factOfDay(now) == nil)
    }

    // MARK: Fact of the day

    @Test func `each day has the first fact of its random order`() throws {
        try insertBrewsForEveryFact()
        // The brews stay in the same time spans on all of these days.
        let days = (0..<25).map { date(daysAgo: -$0) }
        let kinds = days.compactMap { CoffeeFact.Kind.shuffled(for: $0, calendar: calendar).first }
        #expect(Set(kinds).count == CoffeeFact.Kind.allCases.count)

        #expect(try days.map(factOfDay) == kinds.map { expectedFacts[$0] })
    }

    @Test func `the fact stays the same after another brew`() throws {
        insertBrews(4, daysAgo: 800)
        try context.save()
        #expect(try factOfDay(now) == .allBrews(4))

        insertBrews(1, daysAgo: 0)
        try context.save()

        #expect(try factOfDay(now) == .allBrews(5))
    }

    @Test(arguments: ["GMT", "Europe/Berlin", "America/New_York", "Pacific/Auckland"])
    func `the order depends only on the date, not on the time or the time zone`(_ identifier: String) throws {
        let local = Self.calendar(in: try #require(TimeZone(identifier: identifier)))

        for day in 1...20 {
            let noon = try #require(calendar.date(from: DateComponents(year: 2027, month: 3, day: day, hour: 12)))
            let order = CoffeeFact.Kind.shuffled(for: noon, calendar: calendar)
            for (hour, minute) in [(0, 0), (23, 59)] {
                let components = DateComponents(year: 2027, month: 3, day: day, hour: hour, minute: minute)
                let time = try #require(local.date(from: components))
                #expect(CoffeeFact.Kind.shuffled(for: time, calendar: local) == order)
            }
        }
    }

    @Test func `every fact has about the same chance`() {
        let counts = chosenCounts(among: CoffeeFact.Kind.allCases, days: 8000)

        #expect(counts.count == 8)
        #expect(counts.values.allSatisfy { 850...1150 ~= $0 })
    }

    @Test func `the chance stays the same for all others if a fact is skipped`() {
        let counts = chosenCounts(among: [.brews, .peakHour, .beansUsed, .busiestDay, .allBrews], days: 5000)

        #expect(counts.values.allSatisfy { 850...1150 ~= $0 })
    }

    @Test func `a day without enough data for its first fact gets another one`() throws {
        // Only old brews: nothing to tell about the month or the year.
        insertBrews(4, daysAgo: 800)
        try context.save()

        for day in 0..<20 {
            #expect(try factOfDay(date(daysAgo: day)) == .allBrews(4))
        }
    }

    @Test func `brews that leave the time span no longer count on a later day`() throws {
        insertBrews(4, daysAgo: 20)
        insertBrews(3, daysAgo: 0)
        try context.save()

        // Both days are about the brews of the month.
        let days = (0..<200).map { date(daysAgo: -$0) }
            .filter { CoffeeFact.Kind.shuffled(for: $0, calendar: calendar).first == .brews }
        let early = try #require(days.first { $0 < date(daysAgo: -7) })
        let late = try #require(days.first { $0 > date(daysAgo: -20) && $0 < date(daysAgo: -29) })

        #expect(try factOfDay(early) == .brews(7))
        #expect(try factOfDay(late) == .brews(3))
    }
}
