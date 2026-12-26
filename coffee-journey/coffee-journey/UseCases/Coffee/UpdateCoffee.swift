//
//  UpdateCoffee.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//
import Foundation


@MainActor struct UpdateCoffee {
    let repository: CoffeeRepository

    @discardableResult
    func callAsFunction(coffee: Coffee, request: UpdateCoffeeRequest) throws -> Coffee {
        // Checked before anything is changed, so a rejected request leaves the coffee as it was.
        let identity = try CoffeeRules(repository: repository)
            .validIdentity(name: request.name, roaster: request.roaster, excluding: coffee)
        try CoffeeRules.checkRating(request.rating)

        coffee.name = identity.name
        coffee.roaster = identity.roaster
        coffee.roastCategory = request.roastCategory.rawValue
        coffee.rating = request.rating
        coffee.notes = request.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        return try repository.update(coffee)
    }
}
