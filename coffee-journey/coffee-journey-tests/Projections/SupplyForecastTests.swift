//
//  SupplyForecastTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import coffee_journey


@MainActor
struct SupplyForecastTests {

    // Keeps the in-memory store alive for the duration of a test.
    private let context = ModelContext(ContainerFactory.createInMemory())
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeBrew(daysAgo: Double, amount: Double = 18) -> Brew {
        let brew = Brew(date: now.addingTimeInterval(-daysAgo * 24 * 60 * 60), beanAge: nil, amountCoffee: amount,
                        grindSetting: 10, temperature: 94, extractionTime: 30, taste: 3, output: 36, rating: .thumbsUp)
        context.insert(brew)
        return brew
    }

    @Test func countsBrewsLeftAtTheAverageDose() throws {
        let brews = [makeBrew(daysAgo: 3, amount: 18), makeBrew(daysAgo: 2, amount: 20), makeBrew(daysAgo: 1, amount: 19)]

        let forecast = try #require(SupplyForecast(brews: brews, amountLeft: 190))

        #expect(forecast.gramsPerBrew == 19)
        #expect(forecast.brewsLeft == 10)
    }

    @Test func roundsPartialBrewsDown() throws {
        let brews = [makeBrew(daysAgo: 1, amount: 19)]

        let forecast = try #require(SupplyForecast(brews: brews, amountLeft: 273.1))

        #expect(forecast.brewsLeft == 14)
    }

    @Test func usesOnlyTheLatestBrews() throws {
        // Older brews at a different dose shouldn't affect the average.
        let brews = (1...5).map { makeBrew(daysAgo: Double($0), amount: 20) } + (30..<40).map { makeBrew(daysAgo: Double($0), amount: 10) }

        let forecast = try #require(SupplyForecast(brews: brews, amountLeft: 100))

        #expect(forecast.gramsPerBrew == 20)
        #expect(forecast.brewsLeft == 5)
    }

    @Test func ignoresHowOftenYouBrew() throws {
        let brews = [makeBrew(daysAgo: 1), makeBrew(daysAgo: 7), makeBrew(daysAgo: 13)]

        let forecast = try #require(SupplyForecast(brews: brews, amountLeft: 180))

        #expect(forecast.brewsLeft == 10)
    }

    @Test func returnsNilWithoutBrews() {
        #expect(SupplyForecast(brews: [], amountLeft: 200) == nil)
    }

    @Test func returnsNilForAnEmptyCoffee() {
        let brews = (0..<5).map { makeBrew(daysAgo: Double($0)) }

        #expect(SupplyForecast(brews: brews, amountLeft: 0) == nil)
    }
}
