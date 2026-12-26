//
//  CoffeeDraft.swift
//  coffee-journey
//
import Foundation


/// The values of the coffee form while they are being edited.
public struct CoffeeDraft {
    public var name = ""
    public var roaster = ""
    public var roastCategory = RoastCategory.medium
    public var rating = CoffeeConstants.Rating.defaultValue
    public var notes = ""

    // Only asked for when a coffee is added.
    public var amount = CoffeeConstants.Amount.defaultValue
    public var roastDate = Date.now

    public init(
        name: String = "",
        roaster: String = "",
        roastCategory: RoastCategory = RoastCategory.medium,
        rating: Double = CoffeeConstants.Rating.defaultValue,
        notes: String = "",
        amount: Double = CoffeeConstants.Amount.defaultValue,
        roastDate: Date = Date.now
    ) {
        self.name = name
        self.roaster = roaster
        self.roastCategory = roastCategory
        self.rating = rating
        self.notes = notes
        self.amount = amount
        self.roastDate = roastDate
    }

    /// Whether the required fields are filled in. Says nothing about duplicates.
    public var isComplete: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !roaster.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var createRequest: CreateCoffeeRequest {
        CreateCoffeeRequest(name: name, roaster: roaster, roastCategory: roastCategory, amount: amount,
                            roastDate: roastDate, rating: rating, notes: notes)
    }

    public var updateRequest: UpdateCoffeeRequest {
        UpdateCoffeeRequest(name: name, roaster: roaster, roastCategory: roastCategory, rating: rating, notes: notes)
    }
}

extension CoffeeDraft {
    public init(coffee: Coffee) {
        self.init(name: coffee.name, roaster: coffee.roaster, roastCategory: coffee.roast,
                  rating: coffee.rating, notes: coffee.notes)
    }
}
