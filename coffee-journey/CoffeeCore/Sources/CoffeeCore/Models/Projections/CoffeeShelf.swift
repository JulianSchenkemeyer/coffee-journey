//
//  CoffeeShelf.swift
//  coffee-journey
//

import Foundation
import SwiftData


/// The coffees with beans left, the one to use up first at the top. Holds plain values, because a
/// widget shows them after its store is closed.
public nonisolated struct CoffeeShelf: Equatable, Sendable {
    public struct Item: Equatable, Sendable {
        public let roaster: String
        public let name: String
        public let roast: RoastCategory
        /// `nil` if the coffee has no refill. Not turned into the freshness here, because that changes every day.
        public let roastDate: Date?
        public let amountLeft: Double
        /// The share of the beans from the last refill.
        public let fractionLeft: Double
        /// `nil` if the coffee was never brewed.
        public let brewsLeft: Int?

        public init(roaster: String, name: String, roast: RoastCategory, roastDate: Date?,
                    amountLeft: Double, fractionLeft: Double, brewsLeft: Int?) {
            self.roaster = roaster
            self.name = name
            self.roast = roast
            self.roastDate = roastDate
            self.amountLeft = amountLeft
            self.fractionLeft = fractionLeft
            self.brewsLeft = brewsLeft
        }
    }

    /// Oldest roast first. Coffees without a roast date are last.
    public let items: [Item]

    public init(items: [Item]) {
        // Compares days, because the roast date carries whatever time it was entered at.
        // Roaster and name are unique together, so the order is always the same.
        func order(_ item: Item) -> (Date, String, String) {
            (item.roastDate.map { Calendar.current.startOfDay(for: $0) } ?? .distantFuture, item.roaster, item.name)
        }
        self.items = items.sorted { order($0) < order($1) }
    }

    @MainActor public init(in context: ModelContext) throws {
        let inStock = FetchDescriptor<Coffee>(predicate: #Predicate { $0.amountLeft > 0 })
        self.init(items: try context.fetch(inStock).map(Item.init))
    }
}

private extension CoffeeShelf.Item {
    @MainActor init(_ coffee: Coffee) {
        let brews = coffee.brews
        self.init(
            roaster: coffee.roaster,
            name: coffee.name,
            roast: coffee.roast,
            roastDate: coffee.newestRefill?.roastDate,
            amountLeft: coffee.amountLeft,
            fractionLeft: SupplyLevel(brews: brews, amountLeft: coffee.amountLeft, lastRefill: coffee.latestRefillDate)?.fraction ?? 1,
            brewsLeft: SupplyForecast(brews: brews, amountLeft: coffee.amountLeft)?.brewsLeft
        )
    }
}
