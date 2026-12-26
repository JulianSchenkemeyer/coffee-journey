//
//  SweetSpotTrackerTests.swift
//  coffee-journey
//

import CoffeeCore
import Foundation
import Testing
import SwiftData
@testable import coffee_journey


struct SweetSpotTrackerTests {
    private let context = ModelContext(ContainerFactory.createInMemory())
    private let tracker = SweetSpotTracker()

    private func makeRecipe() throws -> Recipe {
        let recipe = Recipe(
            minTemperature: 90, maxTemperature: 94, minGrindSetting: 9, maxGrindSetting: 10,
            minExtractionTime: 28, maxExtractionTime: 32, minBeans: 18, maxBeans: 18,
            minOutput: 36, maxOutput: 36
        )
        context.insert(recipe)
        try context.save()
        return recipe
    }

    @Test func collectsSweetSpotsOfSeveralBrewsPerRecipe() throws {
        let recipe = try makeRecipe()
        let other = try makeRecipe()

        tracker.record(RecipeRangeExpansion(parameters: [.temperature]), for: recipe)
        tracker.record(RecipeRangeExpansion(parameters: [.grindSetting]), for: recipe)

        #expect(tracker.newSweetSpots(for: recipe) == [.temperature, .grindSetting])
        #expect(tracker.newSweetSpots(for: other).isEmpty)
    }

    @Test func ignoresMeasuredResults() throws {
        let recipe = try makeRecipe()

        tracker.record(RecipeRangeExpansion(parameters: [.extractionTime]), for: recipe)
        #expect(tracker.newSweetSpots(for: recipe).isEmpty)

        tracker.record(RecipeRangeExpansion(parameters: [.temperature, .extractionTime]), for: recipe)
        #expect(tracker.newSweetSpots(for: recipe) == [.temperature])
    }

    @Test func markSeenClearsOnlyThatRecipe() throws {
        let seen = try makeRecipe()
        let unseen = try makeRecipe()
        tracker.record(RecipeRangeExpansion(parameters: [.temperature]), for: seen)
        tracker.record(RecipeRangeExpansion(parameters: [.temperature]), for: unseen)

        tracker.markSeen(seen)

        #expect(tracker.newSweetSpots(for: seen).isEmpty)
        #expect(tracker.newSweetSpots(for: unseen) == [.temperature])
    }
}
