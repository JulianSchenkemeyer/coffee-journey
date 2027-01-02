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

    public let coffeeName: String
    /// The values the brew form starts with. `nil` if the coffee has no recipe.
    public let parameters: Parameters?

    public init(coffeeName: String, parameters: Parameters?) {
        self.coffeeName = coffeeName
        self.parameters = parameters
    }

    /// `nil` if no coffee with beans left has been brewed yet.
    @MainActor public init?(in context: ModelContext) throws {
        guard let coffee = try Self.coffee(in: context) else { return nil }

        self.init(
            coffeeName: coffee.name,
            parameters: coffee.lastUsedRecipe.map { recipe in
                Parameters(
                    amountCoffee: recipe.amountBeans,
                    grindSetting: recipe.grindSetting,
                    grindFractionDigits: recipe.grindFractionDigits,
                    temperature: recipe.temperature
                )
            }
        )
    }

    /// The coffee that was brewed last, leaving out those that are used up.
    @MainActor public static func coffee(in context: ModelContext) throws -> Coffee? {
        var latestBrew = FetchDescriptor<Brew>(
            predicate: #Predicate { ($0.coffee?.amountLeft ?? 0) > 0 },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        latestBrew.fetchLimit = 1
        return try context.fetch(latestBrew).first?.coffee
    }
}
