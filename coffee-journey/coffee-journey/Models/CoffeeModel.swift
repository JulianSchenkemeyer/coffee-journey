//
//  CoffeeModel.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//

import Foundation
import SwiftData


typealias Coffee = SchemaV6.Coffee


extension Coffee {
    var lastUsedRecipe: Recipe? {
        recipes.max(by: { $0.lastUsed ?? .distantPast < $1.lastUsed ?? .distantPast })
    }

    // Most recently used first; never-used recipes last.
    var recentRecipes: [Recipe] {
        recipes.sorted { $0.lastUsed ?? .distantPast > $1.lastUsed ?? .distantPast }
    }

    // Recipes are identified by their equipment pair, which must be unique per coffee.
    func hasRecipe(brewer: Equipment?, grinder: Equipment?) -> Bool {
        recipes.contains { $0.brewer == brewer && $0.grinder == grinder }
    }

    var newestRefill: Refill? {
        refills.max(by: { $0.date < $1.date })
    }
    
    // `lastRefill` was not updated by refills before 15 November 2026, so a coffee may still
    // store the date of an older one.
    var latestRefillDate: Date {
        max(lastRefill, newestRefill?.date ?? lastRefill)
    }

    var beanAge: Int? {
        newestRefill.map { BeanFreshness.daysOffRoast($0.roastDate) }
    }
    
    var amount: Double {
        newestRefill?.amount ?? 0
    }

    // Stored as a raw string; unknown values fall back to medium, as in the edit form.
    var roast: RoastCategory {
        RoastCategory(rawValue: roastCategory) ?? .medium
    }
}

extension Coffee: SearchableModel {
    static func search(for term: String) -> Predicate<Coffee>? {
        let t = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        
        return #Predicate<Coffee> { item in
            if term.isEmpty {
                return true
            } else {
                return item.name.localizedStandardContains(t) || item.roaster.localizedStandardContains(t)
            }
        }
    }
}
