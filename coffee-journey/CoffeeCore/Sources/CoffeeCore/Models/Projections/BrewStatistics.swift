//
//  BrewStatistics.swift
//  coffee-journey
//

import Foundation
import SwiftData


/// The time span the stats screen looks at. Each one ends today.
public enum StatsPeriod: CaseIterable, Hashable {
    case week
    case month
    case year
    case all

    /// The size of the buckets that charts over time group brews and refills into.
    public var bucketUnit: Calendar.Component {
        switch self {
        case .week: .day
        case .month: .weekOfYear
        case .year, .all: .month
        }
    }

    /// The first day of the period, or nil for `all`, which starts with the oldest data.
    public func start(now: Date = .now, calendar: Calendar = .current) -> Date? {
        let today = calendar.startOfDay(for: now)
        switch self {
        case .week:
            return calendar.date(byAdding: .day, value: -6, to: today) ?? today
        case .month:
            // At least 30 days, extended to the start of that week, so the first bar of the
            // weekly charts is a whole week and the totals cover the same span as the bars.
            let firstDay = calendar.date(byAdding: .day, value: -29, to: today) ?? today
            return calendar.dateInterval(of: .weekOfYear, for: firstDay)?.start ?? firstDay
        case .year:
            // The current month and the 11 before it, so the monthly charts show 12 whole
            // months, the last one so far, and the totals cover the same span as the bars.
            let monthStart = calendar.dateInterval(of: .month, for: today)?.start ?? today
            return calendar.date(byAdding: .month, value: -11, to: monthStart) ?? monthStart
        case .all:
            return nil
        }
    }
}


/// Overall numbers across all stored brews and refills within one period.
///
/// It covers only the data that still exists: brews of a deleted coffee drop out.
public struct BrewStatistics {
    public let period: StatsPeriod
    /// From the start of the period's first day to the end of today.
    public let interval: DateInterval
    public let brewCount: Int

    public let rhythm: Rhythm
    public let consumption: Consumption
    public let quality: Quality
    public let favorites: Favorites

    public init(brews allBrews: [Brew], refills allRefills: [Refill], period: StatsPeriod, now: Date = .now, calendar: Calendar = .current) {
        // Reading a stored property is slow compared with plain values, so each one is read once.
        let datedBrews = allBrews.map { (date: $0.date, brew: $0) }
        let datedRefills = allRefills.map { (date: $0.date, refill: $0) }

        let today = calendar.startOfDay(for: now)
        let start = period.start(now: now, calendar: calendar)
            ?? calendar.startOfDay(for: min((datedBrews.map(\.date) + datedRefills.map(\.date)).min() ?? today, today))
        let interval = DateInterval(start: start, end: calendar.date(byAdding: .day, value: 1, to: today) ?? now)

        let dates = interval.start..<interval.end
        var bucketing = Bucketing(unit: period.bucketUnit, calendar: calendar)
        let brews = datedBrews.filter { dates.contains($0.date) }
            .map { BrewEntry($0.brew, date: $0.date, bucketing: &bucketing) }
        let refills = datedRefills.filter { dates.contains($0.date) }
            .map { RefillEntry(amount: $0.refill.amount, bucket: bucketing.bucketStart(ofDay: calendar.startOfDay(for: $0.date))) }

        let buckets = Self.bucketStarts(from: interval.start, to: today, unit: period.bucketUnit, calendar: calendar)

        self.period = period
        self.interval = interval
        self.brewCount = brews.count
        self.rhythm = Rhythm(brews: brews, today: today, calendar: calendar)
        self.consumption = Consumption(brews: brews, refills: refills, bucketStarts: buckets)
        self.quality = Quality(brews: brews, bucketStarts: buckets)
        self.favorites = Favorites(brews: brews)
    }

    /// The start of every bucket that overlaps `start...last`, oldest first, including empty ones.
    public static func bucketStarts(from start: Date, to last: Date, unit: Calendar.Component, calendar: Calendar) -> [Date] {
        guard var bucket = calendar.dateInterval(of: unit, for: start)?.start else { return [] }

        var starts: [Date] = []
        while bucket <= last {
            starts.append(bucket)
            guard let next = calendar.date(byAdding: unit, value: 1, to: bucket) else { break }
            bucket = next
        }
        return starts
    }
}


// MARK: - Entries

extension BrewStatistics {
    /// A brew with everything the stats need, read from the model once.
    public struct BrewEntry {
        public let date: Date
        /// The start of the day the brew was made on.
        public let day: Date
        public let weekday: Int
        public let hour: Int
        /// The start of the chart bucket the brew falls into.
        public let bucket: Date

        public let amountCoffee: Double
        public let extractionTime: Int
        public let isThumbsUp: Bool
        public let taste: BrewTaste
        public let ratio: Double?

        public let coffee: Coffee?
        public let recipe: Recipe?

        fileprivate init(_ brew: Brew, date: Date, bucketing: inout Bucketing) {
            let components = bucketing.calendar.dateComponents([.weekday, .hour], from: date)
            self.date = date
            day = bucketing.calendar.startOfDay(for: date)
            weekday = components.weekday ?? 1
            hour = components.hour ?? 0
            bucket = bucketing.bucketStart(ofDay: day)
            let summary = BrewSummary(brew: brew)
            amountCoffee = summary.amountCoffee
            extractionTime = summary.extractionTime
            ratio = summary.ratio
            isThumbsUp = brew.rating == .thumbsUp
            taste = brew.tasteDescription
            coffee = brew.coffee
            recipe = brew.recipe
        }
    }

    public struct RefillEntry {
        public let amount: Double
        public let bucket: Date
    }

    /// Finds the bucket of a day, and remembers it for the other brews of that day.
    fileprivate struct Bucketing {
        let unit: Calendar.Component
        let calendar: Calendar
        private var startsByDay: [Date: Date] = [:]

        init(unit: Calendar.Component, calendar: Calendar) {
            self.unit = unit
            self.calendar = calendar
        }

        mutating func bucketStart(ofDay day: Date) -> Date {
            if let start = startsByDay[day] { return start }
            let start = calendar.dateInterval(of: unit, for: day)?.start ?? day
            startsByDay[day] = start
            return start
        }
    }
}


// MARK: - Rhythm

extension BrewStatistics {
    public struct DayCount: Identifiable, Equatable {
        public let day: Date
        public let count: Int

        public var id: Date { day }
    }

    public struct WeekdayCount: Identifiable, Equatable {
        /// 1 is Sunday, as in `Calendar.component(.weekday, from:)`.
        public let weekday: Int
        public let count: Int

        public var id: Int { weekday }
    }

    public struct HourCount: Identifiable, Equatable {
        /// 0...23
        public let hour: Int
        public let count: Int

        public var id: Int { hour }
    }

    /// When brews happen.
    public struct Rhythm {
        public static let busiestDayCount = 3

        /// Brews per day, counted from the first day with a brew in the period, so a period that
        /// starts before the first brew isn't diluted by days that had no chance of one.
        public let brewsPerDay: Double
        /// Every weekday in the calendar's order, starting with its first weekday.
        public let byWeekday: [WeekdayCount]
        /// Every hour of the day, 0 to 23.
        public let byHour: [HourCount]
        /// The hour with the most brews, the earlier one on a tie. Nil without brews.
        public let peakHour: Int?
        /// The days with the most brews, most brews first and more recent first on a tie.
        public let busiestDays: [DayCount]

        public init(brews: [BrewEntry], today: Date, calendar: Calendar) {
            let countsByDay = Dictionary(grouping: brews, by: \.day).mapValues(\.count)

            if let firstDay = countsByDay.keys.min() {
                let dayCount = (calendar.dateComponents([.day], from: firstDay, to: today).day ?? 0) + 1
                brewsPerDay = Double(brews.count) / Double(max(dayCount, 1))
            } else {
                brewsPerDay = 0
            }

            let countsByWeekday = Dictionary(grouping: brews, by: \.weekday).mapValues(\.count)
            byWeekday = (0..<7).map { offset in
                let weekday = (calendar.firstWeekday - 1 + offset) % 7 + 1
                return WeekdayCount(weekday: weekday, count: countsByWeekday[weekday] ?? 0)
            }

            let countsByHour = Dictionary(grouping: brews, by: \.hour).mapValues(\.count)
            byHour = (0..<24).map { HourCount(hour: $0, count: countsByHour[$0] ?? 0) }
            // Comparing the hours in reverse makes the earlier hour win a tie.
            peakHour = byHour.filter { $0.count > 0 }.max { ($0.count, $1.hour) < ($1.count, $0.hour) }?.hour

            busiestDays = countsByDay
                .map { DayCount(day: $0.key, count: $0.value) }
                .sorted { ($0.count, $0.day) > ($1.count, $1.day) }
                .prefix(Self.busiestDayCount)
                .map { $0 }
        }
    }
}


// MARK: - Consumption

extension BrewStatistics {
    public struct ConsumptionBucket: Identifiable, Equatable {
        public let start: Date
        public let gramsBrewed: Double
        public let gramsBought: Double

        public var id: Date { start }
    }

    /// One coffee brewed in the period and the beans that went into it.
    public struct CoffeeUsage: Identifiable {
        public let coffee: Coffee
        public let gramsBrewed: Double
        public let brewCount: Int

        public var id: PersistentIdentifier { coffee.persistentModelID }
    }

    /// How many beans went into brews compared with how many were bought.
    public struct Consumption {
        public let gramsBrewed: Double
        public let gramsBought: Double
        /// Every coffee brewed in the period, most beans first. Ties go to the coffee
        /// brewed most recently.
        public let coffees: [CoffeeUsage]
        /// Average grams of beans per brew, or nil without brews.
        public let averageDose: Double?
        /// One entry per bucket of the period, including empty ones.
        public let buckets: [ConsumptionBucket]

        public init(brews: [BrewEntry], refills: [RefillEntry], bucketStarts: [Date]) {
            gramsBrewed = brews.map(\.amountCoffee).reduce(0, +)
            gramsBought = refills.map(\.amount).reduce(0, +)
            averageDose = brews.isEmpty ? nil : gramsBrewed / Double(brews.count)
            var groups: [PersistentIdentifier: (coffee: Coffee, brews: [BrewEntry])] = [:]
            for brew in brews {
                guard let coffee = brew.coffee else { continue }
                groups[coffee.persistentModelID, default: (coffee, [])].brews.append(brew)
            }
            coffees = groups.values
                .map { group in
                    (usage: CoffeeUsage(coffee: group.coffee,
                                        gramsBrewed: group.brews.map(\.amountCoffee).reduce(0, +),
                                        brewCount: group.brews.count),
                     latest: group.brews.map(\.date).max() ?? .distantPast)
                }
                .sorted { ($0.usage.gramsBrewed, $0.latest) > ($1.usage.gramsBrewed, $1.latest) }
                .map(\.usage)

            let brewed = Dictionary(grouping: brews, by: \.bucket)
                .mapValues { $0.map(\.amountCoffee).reduce(0, +) }
            let bought = Dictionary(grouping: refills, by: \.bucket)
                .mapValues { $0.map(\.amount).reduce(0, +) }

            buckets = bucketStarts.map {
                ConsumptionBucket(start: $0, gramsBrewed: brewed[$0] ?? 0, gramsBought: bought[$0] ?? 0)
            }
        }
    }
}


// MARK: - Quality

extension BrewStatistics {
    public struct RateBucket: Identifiable, Equatable {
        public let start: Date
        /// 0...1
        public let thumbsUpRate: Double
        public let brewCount: Int

        public var id: Date { start }
    }

    /// Brews grouped by which side of balanced they tasted.
    public struct TasteBalance: Equatable {
        /// Sour or bright.
        public let sourSide: Int
        public let balanced: Int
        /// Dry or bitter.
        public let bitterSide: Int

        public var total: Int { sourSide + balanced + bitterSide }
    }

    /// How the brews turned out.
    public struct Quality {
        /// 0...1, or nil without brews.
        public let thumbsUpRate: Double?
        /// Only buckets that have brews, oldest first.
        public let rateBuckets: [RateBucket]
        public let averageRatio: Double?
        /// In seconds, over brews with a time. A time of 0 means none was taken, as in
        /// `BrewSummary.flowRate`. Nil when no brew has one.
        public let averageExtractionTime: Double?
        public let tasteBalance: TasteBalance

        public init(brews: [BrewEntry], bucketStarts: [Date]) {
            thumbsUpRate = Self.thumbsUpRate(of: brews)

            let brewsByBucket = Dictionary(grouping: brews, by: \.bucket)
            rateBuckets = bucketStarts.compactMap { start in
                guard let bucket = brewsByBucket[start], let rate = Self.thumbsUpRate(of: bucket) else { return nil }
                return RateBucket(start: start, thumbsUpRate: rate, brewCount: bucket.count)
            }

            let countsByTaste = Dictionary(grouping: brews, by: \.taste).mapValues(\.count)

            let ratios = brews.compactMap(\.ratio)
            averageRatio = ratios.isEmpty ? nil : ratios.reduce(0, +) / Double(ratios.count)
            let times = brews.map(\.extractionTime).filter { $0 > 0 }
            averageExtractionTime = times.isEmpty ? nil : Double(times.reduce(0, +)) / Double(times.count)

            let count = { (tastes: [BrewTaste]) in tastes.map { countsByTaste[$0] ?? 0 }.reduce(0, +) }
            tasteBalance = TasteBalance(sourSide: count([.sour, .bright]),
                                        balanced: count([.balanced]),
                                        bitterSide: count([.dry, .bitter]))
        }

        private static func thumbsUpRate(of brews: [BrewEntry]) -> Double? {
            guard !brews.isEmpty else { return nil }
            return Double(brews.filter(\.isThumbsUp).count) / Double(brews.count)
        }
    }
}


// MARK: - Favorites

extension BrewStatistics {
    public struct Favorite<Subject> {
        public let subject: Subject
        public let brewCount: Int
    }

    public struct BestCoffee {
        public let coffee: Coffee
        /// 0...1
        public let thumbsUpRate: Double
        public let brewCount: Int
    }

    /// What gets brewed most.
    public struct Favorites {
        /// Fewer brews than this say too little about a coffee to call it the best.
        public static let minimumBrewsForBest = 5

        public let coffee: Favorite<Coffee>?
        public let roaster: Favorite<String>?
        public let roast: Favorite<RoastCategory>?
        /// The recipe of the latest brew with the favorite brewer and grinder pair, which stands
        /// in for the pair. Brews whose brewer and grinder were both deleted are left out.
        public let equipmentPair: Favorite<Recipe>?
        /// The coffee with the highest thumbs-up rate among those with enough brews.
        public let bestCoffee: BestCoffee?

        private struct EquipmentPairKey: Hashable {
            let brewer: PersistentIdentifier?
            let grinder: PersistentIdentifier?
        }

        public init(brews: [BrewEntry]) {
            coffee = Self.favorite(in: brews, key: { $0.coffee?.persistentModelID }, subject: \.coffee)
            roaster = Self.favorite(in: brews, key: { $0.coffee?.roaster }, subject: { $0.coffee?.roaster })
            roast = Self.favorite(in: brews, key: { $0.coffee?.roast }, subject: { $0.coffee?.roast })
            equipmentPair = Self.favorite(in: brews, key: { (brew: BrewEntry) -> EquipmentPairKey? in
                guard let recipe = brew.recipe, recipe.brewer != nil || recipe.grinder != nil else { return nil }
                return EquipmentPairKey(brewer: recipe.brewer?.persistentModelID, grinder: recipe.grinder?.persistentModelID)
            }, subject: \.recipe)

            // Ranked by rate, then brews, then the latest brew, so a tie has a stable winner.
            bestCoffee = Dictionary(grouping: brews.filter { $0.coffee != nil }) { $0.coffee?.persistentModelID }
                .values
                .filter { $0.count >= Self.minimumBrewsForBest }
                .compactMap { group -> (best: BestCoffee, latest: Date)? in
                    guard let coffee = group.first?.coffee else { return nil }
                    let rate = Double(group.filter(\.isThumbsUp).count) / Double(group.count)
                    return (BestCoffee(coffee: coffee, thumbsUpRate: rate, brewCount: group.count),
                            group.map(\.date).max() ?? .distantPast)
                }
                .max { ($0.best.thumbsUpRate, $0.best.brewCount, $0.latest) < ($1.best.thumbsUpRate, $1.best.brewCount, $1.latest) }?
                .best
        }

        /// The group of brews with the most members. A tie goes to the group brewed most recently.
        private static func favorite<Key: Hashable, Subject>(
            in brews: [BrewEntry],
            key: (BrewEntry) -> Key?,
            subject: (BrewEntry) -> Subject?
        ) -> Favorite<Subject>? {
            var groups: [Key: [BrewEntry]] = [:]
            for brew in brews {
                guard let key = key(brew) else { continue }
                groups[key, default: []].append(brew)
            }

            let winner = groups.values.max { lhs, rhs in
                let lhsLatest = lhs.map(\.date).max() ?? .distantPast
                let rhsLatest = rhs.map(\.date).max() ?? .distantPast
                return (lhs.count, lhsLatest) < (rhs.count, rhsLatest)
            }

            guard let winner,
                  let latest = winner.max(by: { $0.date < $1.date }),
                  let subject = subject(latest) else { return nil }
            return Favorite(subject: subject, brewCount: winner.count)
        }
    }
}
