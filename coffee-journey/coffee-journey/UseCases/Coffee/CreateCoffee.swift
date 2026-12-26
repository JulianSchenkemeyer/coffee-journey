//
//  CreateCoffee.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 25.10.25.
//
import Foundation

@MainActor struct CreateCoffee {
    let repository: CoffeeRepository
    
    @discardableResult
    func callAsFunction(request: CreateCoffeeRequest) throws -> Coffee {
        let identity = try CoffeeRules(repository: repository).validIdentity(name: request.name, roaster: request.roaster)
        try CoffeeRules.checkAmount(request.amount, in: CoffeeConstants.Amount.range)
        try CoffeeRules.checkRating(request.rating)
        try CoffeeRules.checkRoastDate(request.roastDate)

        let newCoffee = Coffee(
            name: identity.name,
            roaster: identity.roaster,
            roastCategory: request.roastCategory.rawValue,
            amount: request.amount,
            amountLeft: request.amount,
            lastRefill: .now,
            brews: [],
            recipes: [],
            totalBrews: 0,
            brewsSinceRefill: 0,
            roastDate: request.roastDate,
            rating: request.rating,
            notes: request.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        return try repository.create(newCoffee)
    }
}
