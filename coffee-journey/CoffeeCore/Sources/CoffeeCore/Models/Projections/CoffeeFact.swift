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
    case favoriteCoffee(roaster: String, name: String, brewCount: Int)
    /// 0...23
    case peakHour(Int)
    case differentCoffees(Int)
    case beansUsed(grams: Double)
    case favoriteRoaster(String, brewCount: Int)
    /// The start of the day.
    case busiestDay(Date, brewCount: Int)
    case allBrews(Int)

    public var period: StatsPeriod { kind.period }

    /// The fact of the day, or `nil` if there is too little data for any. It is random, but the same
    /// all day. Every fact with enough data has the same chance.
    @MainActor public static func ofDay(_ date: Date, in context: ModelContext, calendar: Calendar = .current) throws -> CoffeeFact? {
        var statistics: [StatsPeriod: BrewStatistics] = [:]
        for kind in Kind.shuffled(for: date, calendar: calendar) {
            let stats = try statistics[kind.period]
                ?? BrewStatistics(in: context, period: kind.period, now: date, calendar: calendar)
            statistics[kind.period] = stats
            if let fact = CoffeeFact(kind, from: stats) { return fact }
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

        var period: StatsPeriod {
            switch self {
            case .brews, .favoriteCoffee, .peakHour: .month
            case .differentCoffees, .beansUsed, .favoriteRoaster, .busiestDay: .year
            case .allBrews: .all
            }
        }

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

    nonisolated var kind: Kind {
        switch self {
        case .brews: .brews
        case .favoriteCoffee: .favoriteCoffee
        case .peakHour: .peakHour
        case .differentCoffees: .differentCoffees
        case .beansUsed: .beansUsed
        case .favoriteRoaster: .favoriteRoaster
        case .busiestDay: .busiestDay
        case .allBrews: .allBrews
        }
    }
}


// MARK: - Values

extension CoffeeFact {
    /// Fewer brews than this don't make an interesting fact.
    static let minimumBrews = 3
    static let minimumCoffees = 2

    /// `nil` if there is too little data.
    @MainActor init?(_ kind: Kind, from stats: BrewStatistics) {
        func isEnough(_ brewCount: Int) -> Bool { brewCount >= Self.minimumBrews }

        switch kind {
        case .brews:
            guard isEnough(stats.brewCount) else { return nil }
            self = .brews(stats.brewCount)
        case .favoriteCoffee:
            guard let favorite = stats.favorites.coffee, isEnough(favorite.brewCount) else { return nil }
            self = .favoriteCoffee(roaster: favorite.subject.roaster, name: favorite.subject.name, brewCount: favorite.brewCount)
        case .peakHour:
            guard let hour = stats.rhythm.peakHour, isEnough(stats.rhythm.byHour[hour].count) else { return nil }
            self = .peakHour(hour)
        case .differentCoffees:
            let count = stats.consumption.coffees.count
            guard count >= Self.minimumCoffees else { return nil }
            self = .differentCoffees(count)
        case .beansUsed:
            guard isEnough(stats.brewCount), stats.consumption.gramsBrewed > 0 else { return nil }
            self = .beansUsed(grams: stats.consumption.gramsBrewed)
        case .favoriteRoaster:
            guard let favorite = stats.favorites.roaster, isEnough(favorite.brewCount) else { return nil }
            self = .favoriteRoaster(favorite.subject, brewCount: favorite.brewCount)
        case .busiestDay:
            guard let busiest = stats.rhythm.busiestDays.first, isEnough(busiest.count) else { return nil }
            self = .busiestDay(busiest.day, brewCount: busiest.count)
        case .allBrews:
            guard isEnough(stats.brewCount) else { return nil }
            self = .allBrews(stats.brewCount)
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
