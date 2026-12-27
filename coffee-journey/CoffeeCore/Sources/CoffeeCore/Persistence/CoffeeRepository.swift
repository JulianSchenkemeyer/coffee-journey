//
//  CoffeeRepository.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//
import Foundation
import SwiftData

protocol CoffeeRepository {
    func create(_ coffee: Coffee) throws -> Coffee
    func update(_ coffee: Coffee) throws -> Coffee
    func delete(_ coffee: Coffee) throws
    func exists(name: String, roaster: String, excluding: Coffee?) throws -> Bool
}

@MainActor
final class SwiftDataCoffeeRepository: SwiftDataRepositoryBase<Coffee>, CoffeeRepository {
    func exists(name: String, roaster: String, excluding: Coffee?) throws -> Bool {
        do {
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedRoaster = roaster.trimmingCharacters(in: .whitespacesAndNewlines)
            let orderedSame = ComparisonResult.orderedSame

            let predicate: Predicate<Coffee>
            if let excludedID = excluding?.persistentModelID {
                predicate = #Predicate { coffee in
                    coffee.name.caseInsensitiveCompare(trimmedName) == orderedSame &&
                    coffee.roaster.caseInsensitiveCompare(trimmedRoaster) == orderedSame &&
                    coffee.persistentModelID != excludedID
                }
            } else {
                predicate = #Predicate { coffee in
                    coffee.name.caseInsensitiveCompare(trimmedName) == orderedSame &&
                    coffee.roaster.caseInsensitiveCompare(trimmedRoaster) == orderedSame
                }
            }

            return try context.fetchCount(FetchDescriptor<Coffee>(predicate: predicate)) > 0
        } catch {
            throw PersistenceError.fetchFailed
        }
    }
}
