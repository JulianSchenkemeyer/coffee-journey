//
//  RefillBeans.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 20.11.25.
//
import Foundation


struct RefillBeans {
    let repository: CoffeeRepository
    
    
    @discardableResult
    func callAsFunction(coffee: Coffee, request: RefillRequest) throws -> Coffee {
        try CoffeeRules.checkAmount(request.amount, in: CoffeeConstants.Amount.refillRange)
        try CoffeeRules.checkRoastDate(request.roastDate)

        let refill = Refill(amount: request.amount, roastDate: request.roastDate, date: .now)
        coffee.refills.append(refill)
        
        coffee.lastRefill = refill.date
        coffee.brewsSinceRefill = 0
        if request.keepsOldBeans {
            coffee.amountLeft = (coffee.amountLeft + refill.amount).roundTo(places: 1)
        } else {
            coffee.amountLeft = refill.amount
        }
        
        return try repository.update(coffee)
    }
}
