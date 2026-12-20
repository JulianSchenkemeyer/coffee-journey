//
//  BeanFreshness.swift
//  coffee-journey
//

import Foundation


// Where beans are between resting after the roast and going stale, by days off roast.
struct BeanFreshness {
    enum Phase {
        case resting, peak, good, fading, stale
    }

    let days: Int
    let phase: Phase

    init(roastDate: Date, now: Date = .now, calendar: Calendar = .current) {
        let days = calendar.dateComponents([.day], from: roastDate, to: now).day ?? 0
        self.days = days

        switch days {
        case ..<CoffeeConstants.Freshness.peak.lowerBound: phase = .resting
        case CoffeeConstants.Freshness.peak: phase = .peak
        case ..<CoffeeConstants.Freshness.fading.lowerBound: phase = .good
        case CoffeeConstants.Freshness.fading: phase = .fading
        default: phase = .stale
        }
    }
}
