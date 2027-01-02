//
//  NextBrew.swift
//  coffee-journey
//

import Foundation
import SwiftData


/// What is needed to prepare the next brew: most likely a repeat of the last one. Holds plain values,
/// because a widget shows them after its store is closed.
public nonisolated struct NextBrew: Equatable, Sendable {
    /// What has to be set up before the brew starts.
    public struct Parameters: Equatable, Sendable {
        public let amountCoffee: Double
        public let grindSetting: Double
        public let grindFractionDigits: Int
        public let temperature: Int

        public init(amountCoffee: Double, grindSetting: Double, grindFractionDigits: Int, temperature: Int) {
            self.amountCoffee = amountCoffee
            self.grindSetting = grindSetting
            self.grindFractionDigits = grindFractionDigits
            self.temperature = temperature
        }
    }

    public struct LastShot: Equatable, Sendable {
        public let date: Date
        public let rating: BrewRating
        public let taste: BrewTaste

        public init(date: Date, rating: BrewRating, taste: BrewTaste) {
            self.date = date
            self.rating = rating
            self.taste = taste
        }
    }

    public let coffeeName: String
    /// The values the brew form starts with. `nil` if the coffee has no recipe.
    public let parameters: Parameters?
    /// May have used another recipe than `parameters`, because a new recipe is suggested before its first brew.
    public let lastShot: LastShot

    public init(coffeeName: String, parameters: Parameters?, lastShot: LastShot) {
        self.coffeeName = coffeeName
        self.parameters = parameters
        self.lastShot = lastShot
    }

    /// `nil` if no coffee with beans left has been brewed yet.
    @MainActor public init?(in context: ModelContext) throws {
        guard let brew = try Self.latestBrew(in: context), let coffee = brew.coffee else { return nil }

        self.init(
            coffeeName: coffee.name,
            parameters: coffee.lastUsedRecipe.map { recipe in
                Parameters(
                    amountCoffee: recipe.amountBeans,
                    grindSetting: recipe.grindSetting,
                    grindFractionDigits: recipe.grindFractionDigits,
                    temperature: recipe.temperature
                )
            },
            lastShot: LastShot(date: brew.date, rating: brew.rating, taste: brew.tasteDescription)
        )
    }

    /// The coffee that was brewed last, leaving out those that are used up.
    @MainActor public static func coffee(in context: ModelContext) throws -> Coffee? {
        try latestBrew(in: context)?.coffee
    }

    @MainActor private static func latestBrew(in context: ModelContext) throws -> Brew? {
        var latestBrew = FetchDescriptor<Brew>(
            predicate: #Predicate { ($0.coffee?.amountLeft ?? 0) > 0 },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        latestBrew.fetchLimit = 1
        return try context.fetch(latestBrew).first
    }
}
