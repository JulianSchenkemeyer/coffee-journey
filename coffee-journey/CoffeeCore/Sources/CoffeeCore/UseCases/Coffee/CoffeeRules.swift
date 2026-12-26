//
//  CoffeeRules.swift
//  coffee-journey
//
import Foundation


/// Checks shared by the use cases that write a coffee. Each one throws a `CoffeeError`.
@MainActor struct CoffeeRules {
    let repository: CoffeeRepository

    /// Returns the trimmed name and roaster if they are filled in and no other coffee uses them.
    func validIdentity(name: String, roaster: String, excluding coffee: Coffee? = nil) throws -> (name: String, roaster: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let roaster = roaster.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !roaster.isEmpty else { throw CoffeeError.missingNameOrRoaster }
        guard try !repository.exists(name: name, roaster: roaster, excluding: coffee) else { throw CoffeeError.duplicate }
        return (name, roaster)
    }

    static func checkRating(_ rating: Double) throws {
        guard CoffeeConstants.Rating.range.contains(rating) else { throw CoffeeError.invalidRating }
    }

    static func checkAmount(_ amount: Double, in range: ClosedRange<Double>) throws {
        guard range.contains(amount) else { throw CoffeeError.invalidAmount }
    }

    // Compares days, because the forms only ask for a day.
    static func checkRoastDate(_ date: Date) throws {
        guard Calendar.current.startOfDay(for: date) <= .now else { throw CoffeeError.roastedInFuture }
    }
}
