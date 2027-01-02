//
//  SupplyLevelTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import CoffeeCore


struct SupplyLevelTests {

    // Keeps the in-memory store alive for the duration of a test.
    private let context = ModelContext(ContainerFactory.createInMemory())
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func daysAgo(_ days: Double) -> Date {
        now.addingTimeInterval(-days * 24 * 60 * 60)
    }

    private func makeBrew(daysAgo days: Double, amount: Double = 18) -> Brew {
        let brew = Brew(date: daysAgo(days), beanAge: nil, amountCoffee: amount,
                        grindSetting: 10, temperature: 94, extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp)
        context.insert(brew)
        return brew
    }

    @Test func isFullWithoutBrewsSinceRefill() throws {
        let level = try #require(SupplyLevel(brews: [], amountLeft: 250, lastRefill: daysAgo(1)))

        #expect(level.fraction == 1)
    }

    @Test func comparesLeftoverWithAmountAtRefill() throws {
        let brews = [makeBrew(daysAgo: 2, amount: 20), makeBrew(daysAgo: 1, amount: 30)]

        let level = try #require(SupplyLevel(brews: brews, amountLeft: 150, lastRefill: daysAgo(3)))

        #expect(level.fraction == 0.75)
    }

    @Test func ignoresBrewsBeforeTheLastRefill() throws {
        let brews = [makeBrew(daysAgo: 10, amount: 18), makeBrew(daysAgo: 1, amount: 50)]

        let level = try #require(SupplyLevel(brews: brews, amountLeft: 50, lastRefill: daysAgo(5)))

        #expect(level.fraction == 0.5)
    }

    @Test func isNilWhenEmpty() {
        #expect(SupplyLevel(brews: [makeBrew(daysAgo: 1)], amountLeft: 0, lastRefill: daysAgo(3)) == nil)
    }

    @Test func amountAtRefillIncludesBeansKeptFromBefore() throws {
        // 100 g were left when 250 g were added.
        let brews = [makeBrew(daysAgo: 5, amount: 150), makeBrew(daysAgo: 1, amount: 20)]

        let level = try #require(SupplyLevel(brews: brews, amountLeft: 330, lastRefill: daysAgo(3)))

        #expect(level.amountAtRefill == 350)
    }

    @Test func `the supply is low below a fifth`() {
        #expect(SupplyLevel.isLow(0.19))
        #expect(!SupplyLevel.isLow(0.2))
    }
}
