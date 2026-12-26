//
//  CoffeeUseCases.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//

import Foundation
import SwiftData


public struct CoffeeUseCases {
    public var create: @MainActor (CreateCoffeeRequest) throws -> Coffee
    public var update: @MainActor (Coffee, UpdateCoffeeRequest) throws -> Coffee
    public var delete: @MainActor (Coffee) throws -> Void
    public var checkExists: @MainActor (String, String, Coffee?) throws -> Bool
    public var refill: @MainActor (Coffee, Refill, Bool) throws -> Coffee
    public var empty: @MainActor (Coffee) throws -> Coffee

    public init(
        create: @escaping @MainActor (CreateCoffeeRequest) throws -> Coffee,
        update: @escaping @MainActor (Coffee, UpdateCoffeeRequest) throws -> Coffee,
        delete: @escaping @MainActor (Coffee) throws -> Void,
        checkExists: @escaping @MainActor (String, String, Coffee?) throws -> Bool,
        refill: @escaping @MainActor (Coffee, Refill, Bool) throws -> Coffee,
        empty: @escaping @MainActor (Coffee) throws -> Coffee
    ) {
        self.create = create
        self.update = update
        self.delete = delete
        self.checkExists = checkExists
        self.refill = refill
        self.empty = empty
    }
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
