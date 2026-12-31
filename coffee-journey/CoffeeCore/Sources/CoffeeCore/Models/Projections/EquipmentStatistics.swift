//
//  EquipmentStatistics.swift
//  coffee-journey
//

import Foundation
import SwiftData


/// Numbers about one piece of equipment, from its maintenances and the brews made with it.
///
/// Brews are found through the recipes of the equipment, so it covers only the data that still
/// exists: brews of a deleted coffee or recipe drop out. `Equipment.totalUses` keeps counting them.
public struct EquipmentStatistics {
    /// More coffees than this are too many to take in at a glance.
    static let grindSettingsCount = 5
    /// Only brews of this many months decide which coffees those are, so that a new coffee
    /// doesn't have to overtake the whole history first.
    static let grindSettingsMonths = 6

    /// Nil without logged brews, which is always the case for equipment that recipes don't use.
    public let brews: BrewFigures?
    /// The current month and the 11 before it, oldest first, including empty ones.
    public let monthlyUses: [MonthlyUses]
    public let maintenance: Maintenance
    /// The coffees brewed most in the last six months, most brews first and more recently
    /// brewed first on a tie. Empty unless the equipment is a grinder that was used in that time.
    public let grindSettings: [CoffeeGrindSettings]

    public init(equipment: Equipment, now: Date = .now, calendar: Calendar = .current) {
        // A set, because a recipe could be linked to the equipment as both brewer and grinder.
        let entries = Set(equipment.brewerRecipes + equipment.grinderRecipes)
            .flatMap(\.brews)
            .map(BrewEntry.init)

        brews = BrewFigures(brews: entries)
        monthlyUses = Self.monthlyUses(of: entries, now: now, calendar: calendar)
        maintenance = Maintenance(equipment: equipment, brewDates: entries.map(\.date), now: now, calendar: calendar)
        grindSettings = equipment.type == .grinder ? Self.grindSettings(of: entries, now: now, calendar: calendar) : []
    }

    /// A brew with everything the statistics need, read from the model once.
    fileprivate struct BrewEntry {
        let date: Date
        let amountCoffee: Double
        let grindSetting: Double
        let isThumbsUp: Bool
        let coffee: Coffee?

        init(_ brew: Brew) {
            date = brew.date
            amountCoffee = brew.amountCoffee
            grindSetting = brew.grindSetting
            isThumbsUp = brew.rating == .thumbsUp
            coffee = brew.coffee
        }
    }
}


// MARK: - Brews

extension EquipmentStatistics {
    public struct BrewFigures {
        /// 0...1
        public let thumbsUpRate: Double
        public let gramsBrewed: Double
        public let coffeeCount: Int
        public let firstUse: Date
        public let lastUse: Date

        fileprivate init?(brews: [BrewEntry]) {
            let dates = brews.map(\.date)
            guard let first = dates.min(), let last = dates.max() else { return nil }
            thumbsUpRate = Double(brews.filter(\.isThumbsUp).count) / Double(brews.count)
            gramsBrewed = brews.map(\.amountCoffee).reduce(0, +)
            coffeeCount = Set(brews.compactMap { $0.coffee?.persistentModelID }).count
            firstUse = first
            lastUse = last
        }
    }

    public struct MonthlyUses: Identifiable, Equatable {
        /// The first day of the month.
        public let start: Date
        public let count: Int

        public var id: Date { start }
    }

    private static func monthlyUses(of brews: [BrewEntry], now: Date, calendar: Calendar) -> [MonthlyUses] {
        let period = StatsPeriod.year
        let start = period.start(now: now, calendar: calendar) ?? now
        let months = BrewStatistics.bucketStarts(from: start, to: now, unit: period.bucketUnit, calendar: calendar)
        let counts = Dictionary(grouping: brews) { calendar.dateInterval(of: period.bucketUnit, for: $0.date)?.start }
            .mapValues(\.count)
        return months.map { MonthlyUses(start: $0, count: counts[$0] ?? 0) }
    }
}


// MARK: - Maintenance

extension EquipmentStatistics {
    /// Distances between maintenances are uses, or calendar days for equipment whose uses
    /// aren't counted (`Equipment.countsUses`).
    public struct MaintenanceEntry: Identifiable {
        public let id: PersistentIdentifier
        public let date: Date
        public let completedSteps: [String]
        /// The distance to the maintenance before. Nil for the first one.
        public let sincePrevious: Int?
    }

    public struct Maintenance {
        /// Newest first.
        public let entries: [MaintenanceEntry]
        /// The distance from the last maintenance to now. Without one, all counted uses, or nil for days.
        public let sinceLast: Int?
        /// The median distance between two maintenances. Two maintenances without a use or a day in
        /// between say nothing about the habit and are left out. Nil if nothing remains.
        public let typical: Int?

        fileprivate init(equipment: Equipment, brewDates: [Date], now: Date, calendar: Calendar) {
            func days(from start: Date, to end: Date) -> Int {
                calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
            }
            func distance(from start: Date, to end: Date) -> Int {
                // A brew at the time of a maintenance counts as after it, as in `DeleteBrew`.
                equipment.countsUses ? brewDates.count { $0 >= start && $0 < end } : days(from: start, to: end)
            }

            let instances = (equipment.maintenanceTemplate?.instances ?? []).sorted { $0.completedAt > $1.completedAt }
            let previousDates = instances.dropFirst().map(\.completedAt) + [nil]
            entries = zip(instances, previousDates).map { instance, previous in
                MaintenanceEntry(
                    id: instance.persistentModelID,
                    date: instance.completedAt,
                    completedSteps: instance.completedSteps,
                    sincePrevious: previous.map { distance(from: $0, to: instance.completedAt) }
                )
            }
            sinceLast = equipment.countsUses
                ? equipment.usesSinceLastMaintenance ?? 0
                : equipment.lastMaintenance.map { max(0, days(from: $0, to: now)) }
            typical = Self.median(entries.compactMap(\.sincePrevious).filter { $0 > 0 })
        }

        /// The median, because one long break would distort an average of a few values.
        private static func median(_ values: [Int]) -> Int? {
            guard !values.isEmpty else { return nil }
            let sorted = values.sorted()
            // The same value twice for an odd count.
            return (sorted[(sorted.count - 1) / 2] + sorted[sorted.count / 2]) / 2
        }
    }
}


// MARK: - Grind settings

extension EquipmentStatistics {
    /// The settings one coffee was ground with.
    public struct CoffeeGrindSettings: Identifiable {
        public let coffee: Coffee
        /// The lowest to the highest setting of all thumbs-up brews, or nil without one.
        public let goodRange: ClosedRange<Double>?
        /// The setting of the latest brew, whatever its rating.
        public let latest: Double
        let latestBrewDate: Date
        /// Only the brews of the last six months, while the other values cover all brews.
        let recentBrewCount: Int

        public var id: PersistentIdentifier { coffee.persistentModelID }
    }

    private static func grindSettings(of brews: [BrewEntry], now: Date, calendar: Calendar) -> [CoffeeGrindSettings] {
        let today = calendar.startOfDay(for: now)
        let recentStart = calendar.date(byAdding: .month, value: -grindSettingsMonths, to: today) ?? today

        let settings = Dictionary(grouping: brews, by: \.coffee)
            .compactMap { coffee, brews -> CoffeeGrindSettings? in
                let recentBrewCount = brews.count { $0.date >= recentStart }
                guard let coffee, recentBrewCount > 0,
                      let latest = brews.max(by: { $0.date < $1.date }) else { return nil }
                let good = brews.filter(\.isThumbsUp).map(\.grindSetting)
                let goodRange = good.min().flatMap { min in good.max().map { min...$0 } }
                return CoffeeGrindSettings(coffee: coffee, goodRange: goodRange, latest: latest.grindSetting,
                                           latestBrewDate: latest.date, recentBrewCount: recentBrewCount)
            }
            .sorted { ($0.recentBrewCount, $0.latestBrewDate) > ($1.recentBrewCount, $1.latestBrewDate) }
        return Array(settings.prefix(grindSettingsCount))
    }
}
