//
//  SupplyForecast.swift
//  coffee-journey
//

import Foundation


// Typical dose of the latest brews and how many more brews the remaining beans allow at that dose.
struct SupplyForecast {
    static let sampleSize = 5

    let gramsPerBrew: Double
    let brewsLeft: Int

    init?(brews: [Brew], amountLeft: Double) {
        guard amountLeft > 0 else { return nil }

        let recent = brews.sorted { $0.date > $1.date }.prefix(Self.sampleSize)
        guard !recent.isEmpty else { return nil }

        let gramsPerBrew = recent.map(\.amountCoffee).reduce(0, +) / Double(recent.count)
        guard gramsPerBrew > 0 else { return nil }

        self.gramsPerBrew = gramsPerBrew
        // Rounded down: a partial dose isn't a brew.
        self.brewsLeft = Int(amountLeft / gramsPerBrew)
    }
}
