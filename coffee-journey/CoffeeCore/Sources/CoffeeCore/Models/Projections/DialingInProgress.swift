//
//  DialingInProgress.swift
//  coffee-journey
//

import Foundation

// A recipe's brews in date order, numbered from 1, with a rolling trend over
// the last 3 brews and the brews that came first after a refill.
public struct DialingInProgress {
    public struct Point: Identifiable {
        public let number: Int
        public let date: Date
        public let taste: Int
        public let clarity: Int?
        public let rating: BrewRating
        public let tasteAverage: Double
        // Averaged over brews that have a clarity only; nil when this brew has none.
        public let clarityAverage: Double?

        public var id: Int { number }
    }

    public let points: [Point]
    // Brew numbers that are the first brew after a refill. Never brew 1:
    // a refill before any brew has nothing to mark a change against.
    public let refillMarkers: [Int]

    public init(brews: [Brew], refills: [Refill]) {
        // Each date is read once: reading a stored property is slow compared with sorting plain values.
        let sorted = brews.map { (date: $0.date, brew: $0) }.sorted { $0.date < $1.date }
        let refillDates = refills.map(\.date)

        var tastes: [Int] = []
        var clarities: [Int] = []
        points = sorted.enumerated().map { index, entry in
            let (date, brew) = entry
            let taste = brew.taste
            let clarity = brew.clarity
            tastes.append(taste)
            var clarityAverage: Double?
            if let clarity {
                clarities.append(clarity)
                clarityAverage = Self.trailingAverage(clarities)
            }
            return Point(
                number: index + 1,
                date: date,
                taste: taste,
                clarity: clarity,
                rating: brew.rating,
                tasteAverage: Self.trailingAverage(tastes),
                clarityAverage: clarityAverage
            )
        }

        refillMarkers = sorted.indices.dropFirst().filter { index in
            refillDates.contains { sorted[index - 1].date < $0 && $0 <= sorted[index].date }
        }.map { $0 + 1 }
    }

    // Mean of the last 3 values, or of all of them while there are fewer.
    private static func trailingAverage(_ values: [Int]) -> Double {
        let recent = values.suffix(3)
        return Double(recent.reduce(0, +)) / Double(recent.count)
    }
}
