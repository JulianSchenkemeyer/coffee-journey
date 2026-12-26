//
//  CoffeeDraft.swift
//  coffee-journey
//
import Foundation


/// The values of the coffee form while they are being edited.
struct CoffeeDraft {
    var name = ""
    var roaster = ""
    var roastCategory = RoastCategory.medium
    var rating = CoffeeConstants.Rating.defaultValue
    var notes = ""

    // Only asked for when a coffee is added.
    var amount = CoffeeConstants.Amount.defaultValue
    var roastDate = Date.now

    /// Whether the required fields are filled in. Says nothing about duplicates.
    var isComplete: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !roaster.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var createRequest: CreateCoffeeRequest {
        CreateCoffeeRequest(name: name, roaster: roaster, roastCategory: roastCategory, amount: amount,
                            roastDate: roastDate, rating: rating, notes: notes)
    }

    var updateRequest: UpdateCoffeeRequest {
        UpdateCoffeeRequest(name: name, roaster: roaster, roastCategory: roastCategory, rating: rating, notes: notes)
    }
}

extension CoffeeDraft {
    init(coffee: Coffee) {
        self.init(name: coffee.name, roaster: coffee.roaster, roastCategory: coffee.roast,
                  rating: coffee.rating, notes: coffee.notes)
    }
}
