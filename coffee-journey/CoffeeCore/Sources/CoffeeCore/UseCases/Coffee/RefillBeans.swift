//
//  RefillBeans.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 20.11.25.
//
import Foundation


@MainActor struct RefillBeans {
    let repository: CoffeeRepository
    
    
    @discardableResult
    func callAsFunction(coffee: Coffee, refill: Refill, dumpRest: Bool = false) throws -> Coffee {
        try CoffeeRules.checkAmount(refill.amount, in: CoffeeConstants.Amount.refillRange)
        try CoffeeRules.checkRoastDate(refill.roastDate)

        coffee.refills.append(refill)
        
        coffee.lastRefill = refill.date
        coffee.brewsSinceRefill = 0
        if dumpRest {
            coffee.amountLeft = refill.amount
        } else {
            coffee.amountLeft = (coffee.amountLeft + refill.amount).roundTo(places: 1)
        }
        
        return try repository.update(coffee)
    }
}
