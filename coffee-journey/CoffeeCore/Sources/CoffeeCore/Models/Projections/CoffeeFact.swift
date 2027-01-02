//
//  CoffeeFact.swift
//  coffee-journey
//

import Foundation
import SwiftData


/// Something to know about the brews of a time span, just for fun. Holds plain values, because a
/// widget shows them after its store is closed.
public nonisolated enum CoffeeFact: Equatable, Sendable {
    case brews(Int)
    case favoriteCoffee(String, brewCount: Int)
    /// 0...23
    case peakHour(Int)
    case differentCoffees(Int)
    case beansUsed(grams: Double)
    case favoriteRoaster(String, brewCount: Int)
    /// The start of the day.
    case busiestDay(Date, brewCount: Int)
    case allBrews(Int)

    /// The fact of the day, or `nil` if there is too little data for any. It is random, but the same
    /// all day. Every fact with enough data has the same chance.
    @MainActor public static func ofDay(_ date: Date, in context: ModelContext, calendar: Calendar = .current) throws -> CoffeeFact? {
        try firstAvailable(on: date, calendar: calendar) { try CoffeeFact($0, on: date, in: context, calendar: calendar) }
    }

    /// Goes through all kinds in the random order of the day, until `fact` returns something.
    @MainActor static func firstAvailable(on date: Date, calendar: Calendar, fact: (Kind) throws -> CoffeeFact?) rethrows -> CoffeeFact? {
        for kind in Kind.shuffled(for: date, calendar: calendar) {
            if let fact = try fact(kind) { return fact }
        }
        return nil
    }
}


// MARK: - Kinds

extension CoffeeFact {
    nonisolated enum Kind: CaseIterable {
        case brews, favoriteCoffee, peakHour
        case differentCoffees, beansUsed, favoriteRoaster, busiestDay
        case allBrews

        /// All kinds in a random order that depends only on the day. A widget can't remember what it
        /// has chosen, and this way it doesn't have to.
        static func shuffled(for date: Date, calendar: Calendar) -> [Kind] {
            // Counts from a date in the calendar instead of a fixed moment, so that the same day has the
            // same number in every time zone. `ordinality(of:in:for:)` is off by one around midnight.
            let firstDay = calendar.date(from: DateComponents(year: 2001, month: 1, day: 1)) ?? .distantPast
            let day = calendar.days(from: firstDay, to: date)
            var generator = SeededGenerator(seed: UInt64(bitPattern: Int64(day)))
            return allCases.shuffled(using: &generator)
        }
    }
}


// MARK: - Values

extension CoffeeFact {
    /// Fewer brews than this don't make an interesting fact.
    static let minimumBrews = 3
    static let minimumCoffees = 2

    /// `nil` if there is too little data.
    @MainActor init?(_ kind: Kind, on date: Date, in context: ModelContext, calendar: Calendar) throws {
        func statistics(_ period: StatsPeriod) throws -> BrewStatistics {
            try BrewStatistics(in: context, period: period, now: date, calendar: calendar)
        }
        func isEnough(_ brewCount: Int) -> Bool { brewCount >= Self.minimumBrews }

        switch kind {
        case .brews:
            let count = try statistics(.month).brewCount
            guard isEnough(count) else { return nil }
            self = .brews(count)
        case .favoriteCoffee:
            guard let favorite = try statistics(.month).favorites.coffee, isEnough(favorite.brewCount) else { return nil }
            self = .favoriteCoffee(favorite.subject.name, brewCount: favorite.brewCount)
        case .peakHour:
            let rhythm = try statistics(.month).rhythm
            guard let hour = rhythm.peakHour, isEnough(rhythm.byHour[hour].count) else { return nil }
            self = .peakHour(hour)
        case .differentCoffees:
            let count = try statistics(.year).consumption.coffees.count
            guard count >= Self.minimumCoffees else { return nil }
            self = .differentCoffees(count)
        case .beansUsed:
            let stats = try statistics(.year)
            guard isEnough(stats.brewCount), stats.consumption.gramsBrewed > 0 else { return nil }
            self = .beansUsed(grams: stats.consumption.gramsBrewed)
        case .favoriteRoaster:
            guard let favorite = try statistics(.year).favorites.roaster, isEnough(favorite.brewCount) else { return nil }
            self = .favoriteRoaster(favorite.subject, brewCount: favorite.brewCount)
        case .busiestDay:
            guard let busiest = try statistics(.year).rhythm.busiestDays.first, isEnough(busiest.count) else { return nil }
            self = .busiestDay(busiest.day, brewCount: busiest.count)
        case .allBrews:
            // Only counted, because loading every brew could take most of the memory a widget has.
            // Ends with the day, like `BrewStatistics`.
            let end = calendar.dateInterval(of: .day, for: date)?.end ?? date
            let count = try context.fetchCount(FetchDescriptor<Brew>(predicate: #Predicate { $0.date < end }))
            guard isEnough(count) else { return nil }
            self = .allBrews(count)
        }
    }
}

private extension BrewStatistics {
    /// Loads only the brews of the period. Refills are left out, because no fact is about them.
    init(in context: ModelContext, period: StatsPeriod, now: Date, calendar: Calendar) throws {
        var descriptor = FetchDescriptor<Brew>()
        if let start = period.start(now: now, calendar: calendar) {
            descriptor.predicate = #Predicate { $0.date >= start }
        }
        self.init(brews: try context.fetch(descriptor), refills: [], period: period, now: now, calendar: calendar)
    }
}


/// Gives the same numbers for the same seed, unlike the generator of the system (SplitMix64).
private nonisolated struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
