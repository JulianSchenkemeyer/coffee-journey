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

    /// The facts that come up in the days around now. The brews stay in the same time spans.
    private func facts(among count: Int = 400, from stats: [StatsPeriod: BrewStatistics]) -> [CoffeeFact] {
        (0..<count).compactMap { offset in
            CoffeeFact.Kind.shuffled(for: date(daysAgo: offset), calendar: calendar).lazy
                .compactMap { kind in stats[kind.period].flatMap { CoffeeFact(kind, from: $0) } }.first
        }
    }

    private func statistics() throws -> [StatsPeriod: BrewStatistics] {
        let brews = try context.fetch(FetchDescriptor<Brew>())
        return Dictionary(uniqueKeysWithValues: StatsPeriod.allCases.map {
            ($0, BrewStatistics(brews: brews, refills: [], period: $0, now: now, calendar: calendar))
        })
    }

    private func fact(_ kind: CoffeeFact.Kind) throws -> CoffeeFact? {
        try statistics()[kind.period].flatMap { CoffeeFact(kind, from: $0) }
    }

    // MARK: Values

    @Test func `each fact has the value of its time span`() throws {
        try insertBrewsForEveryFact()

        #expect(try fact(.brews) == .brews(4))
        #expect(try fact(.favoriteCoffee) == .favoriteCoffee(roaster: "Small", name: "Recent", brewCount: 3))
        #expect(try fact(.peakHour) == .peakHour(9))
        #expect(try fact(.differentCoffees) == .differentCoffees(2))
        #expect(try fact(.beansUsed) == .beansUsed(grams: 172))
        #expect(try fact(.favoriteRoaster) == .favoriteRoaster("Big", brewCount: 6))
        #expect(try fact(.busiestDay) == .busiestDay(date(daysAgo: 100, hour: 0), brewCount: 5))
        #expect(try fact(.allBrews) == .allBrews(11))
    }

    @Test(arguments: CoffeeFact.Kind.allCases)
    func `a fact knows its kind`(_ kind: CoffeeFact.Kind) throws {
        try insertBrewsForEveryFact()

        #expect(try fact(kind)?.kind == kind)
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

    @Test func `the fact stays the same all day, also after another brew`() throws {
        try insertBrewsForEveryFact()

        for day in 0..<20 {
            let morning = try factOfDay(date(daysAgo: -day, hour: 0))
            #expect(morning != nil)
            #expect(try factOfDay(date(daysAgo: -day, hour: 23)) == morning)
        }

        let before = try (0..<20).map { try factOfDay(date(daysAgo: -$0))?.kind }
        insertBrews(1, daysAgo: 0)
        try context.save()
        #expect(try (0..<20).map { try factOfDay(date(daysAgo: -$0))?.kind } == before)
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

    @Test func `every fact has about the same chance`() throws {
        try insertBrewsForEveryFact()

        let counts = Dictionary(grouping: facts(among: 8000, from: try statistics()), by: \.kind).mapValues(\.count)

        for kind in CoffeeFact.Kind.allCases {
            #expect(850...1150 ~= counts[kind] ?? 0, "\(kind)")
        }
    }

    @Test func `the chance stays the same for all others if a fact is skipped`() throws {
        // Brews without a coffee: no favorites and no different coffees.
        insertBrews(4, daysAgo: 1)

        let counts = Dictionary(grouping: facts(among: 5000, from: try statistics()), by: \.kind).mapValues(\.count)

        #expect(Set(counts.keys) == [.brews, .peakHour, .beansUsed, .busiestDay, .allBrews])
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
