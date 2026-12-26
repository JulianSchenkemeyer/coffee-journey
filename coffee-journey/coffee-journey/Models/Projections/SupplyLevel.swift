//
//  SupplyLevel.swift
//  coffee-journey
//

import Foundation


// How many beans there were after the last refill, and the share of them still left.
// The amount at refill isn't stored (a refill can top up leftovers), so it is
// reconstructed as what's left plus the doses brewed since then.
struct SupplyLevel {
    let fraction: Double
    let amountAtRefill: Double

    init?(brews: [Brew], amountLeft: Double, lastRefill: Date) {
        guard amountLeft > 0 else { return nil }

        let usedSinceRefill = brews
            .filter { $0.date >= lastRefill }
            .map(\.amountCoffee)
            .reduce(0, +)

        self.amountAtRefill = amountLeft + usedSinceRefill
        self.fraction = amountLeft / amountAtRefill
    }
}
