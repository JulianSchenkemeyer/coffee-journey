//
//  BeanFreshness.swift
//  coffee-journey
//

import Foundation


// Where beans are between resting after the roast and going stale, by days off roast.
public struct BeanFreshness {
    public enum Phase {
        case resting, peak, good, fading, stale
    }

    public let days: Int
    public let phase: Phase

    public init(roastDate: Date, now: Date = .now, calendar: Calendar = .current) {
        let days = Self.daysOffRoast(roastDate, now: now, calendar: calendar)
        self.days = days

        switch days {
        case ..<CoffeeConstants.Freshness.peak.lowerBound: phase = .resting
        case CoffeeConstants.Freshness.peak: phase = .peak
        case ..<CoffeeConstants.Freshness.fading.lowerBound: phase = .good
        case CoffeeConstants.Freshness.fading: phase = .fading
        default: phase = .stale
        }
    }

    // Calendar days, because the roast date carries whatever time it was entered at.
    // nonisolated: read from the (nonisolated) Coffee model extension.
    nonisolated static func daysOffRoast(_ roastDate: Date, now: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.days(from: roastDate, to: now)
    }
}
