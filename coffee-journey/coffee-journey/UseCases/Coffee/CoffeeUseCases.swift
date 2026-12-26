//
//  CoffeeUseCases.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//

import Foundation
import SwiftData


struct CoffeeUseCases {
    var create: @MainActor (CreateCoffeeRequest) throws -> Coffee
    var update: @MainActor (Coffee, UpdateCoffeeRequest) throws -> Coffee
    var delete: @MainActor (Coffee) throws -> Void
    var checkExists: @MainActor (String, String, Coffee?) throws -> Bool
    var refill: @MainActor (Coffee, Refill, Bool) throws -> Coffee
    var empty: @MainActor (Coffee) throws -> Coffee
}

enum CoffeeUseCaseFactory {
    
    @MainActor
    static func make(repository: any CoffeeRepository) -> CoffeeUseCases {
        let create = CreateCoffee(repository: repository).callAsFunction
        let update = UpdateCoffee(repository: repository).callAsFunction
        let delete = DeleteCoffee(repository: repository).callAsFunction
        let checkExists = CheckCoffeeExists(repository: repository).callAsFunction
        let refill = RefillBeans(repository: repository).callAsFunction
        let empty = EmptyBeans(repository: repository).callAsFunction
        
        return CoffeeUseCases(
            create: create,
            update: update,
            delete: delete,
            checkExists: checkExists,
            refill: refill,
            empty: empty
        )
    }
}
