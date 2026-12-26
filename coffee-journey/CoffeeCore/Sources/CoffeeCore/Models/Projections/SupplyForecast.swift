//
//  SupplyForecast.swift
//  coffee-journey
//

import Foundation


// Typical dose of the latest brews and how many more brews the remaining beans allow at that dose.
public struct SupplyForecast {
    public static let sampleSize = 5

    public let gramsPerBrew: Double
    public let brewsLeft: Int

    public init?(brews: [Brew], amountLeft: Double) {
        guard amountLeft > 0 else { return nil }

        // Each date is read once: reading a stored property is slow compared with sorting plain values.
        let recent = brews.map { (date: $0.date, brew: $0) }
            .sorted { $0.date > $1.date }
            .prefix(Self.sampleSize)
            .map(\.brew)
        guard !recent.isEmpty else { return nil }

        let gramsPerBrew = recent.map(\.amountCoffee).reduce(0, +) / Double(recent.count)
        guard gramsPerBrew > 0 else { return nil }

        self.gramsPerBrew = gramsPerBrew
        // Rounded down: a partial dose isn't a brew.
        self.brewsLeft = Int(amountLeft / gramsPerBrew)
    }
}
