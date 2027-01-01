//
//  CurrentCoffee.swift
//  coffee-journey
//

import Foundation
import SwiftData


/// The coffee that was brewed last, leaving out those that are used up. Holds plain values, because
/// a widget shows them after its store is closed.
public nonisolated struct CurrentCoffee: Equatable, Sendable {
    public let name: String
    public let amountLeft: Double
    public let brewsLeft: Int?
    public let roastDate: Date?

    public init(name: String, amountLeft: Double, brewsLeft: Int?, roastDate: Date?) {
        self.name = name
        self.amountLeft = amountLeft
        self.brewsLeft = brewsLeft
        self.roastDate = roastDate
    }

    /// `nil` if no coffee with beans left has been brewed yet.
    @MainActor public init?(in context: ModelContext) throws {
        var latestBrew = FetchDescriptor<Brew>(
            predicate: #Predicate { ($0.coffee?.amountLeft ?? 0) > 0 },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        latestBrew.fetchLimit = 1
        guard let coffee = try context.fetch(latestBrew).first?.coffee else { return nil }

        self.init(
            name: coffee.name,
            amountLeft: coffee.amountLeft,
            brewsLeft: SupplyForecast(brews: coffee.brews, amountLeft: coffee.amountLeft)?.brewsLeft,
            roastDate: coffee.newestRefill?.roastDate
        )
    }
}
