//
//  CoffeeModel.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//

import Foundation
import SwiftData


public typealias Coffee = SchemaV6.Coffee


extension Coffee {
    public var lastUsedRecipe: Recipe? {
        recipes.max(by: { $0.lastUsed ?? .distantPast < $1.lastUsed ?? .distantPast })
    }

    // Most recently used first; never-used recipes last.
    public var recentRecipes: [Recipe] {
        recipes.sorted { $0.lastUsed ?? .distantPast > $1.lastUsed ?? .distantPast }
    }

    // Recipes are identified by their equipment pair, which must be unique per coffee.
    func hasRecipe(brewer: Equipment, grinder: Equipment) -> Bool {
        recipes.contains { $0.brewer == brewer && $0.grinder == grinder }
    }

    public var newestRefill: Refill? {
        refills.max(by: { $0.date < $1.date })
    }
    
    // `lastRefill` was not updated by refills before 15 November 2026, so a coffee may still
    // store the date of an older one.
    public var latestRefillDate: Date {
        max(lastRefill, newestRefill?.date ?? lastRefill)
    }

    public var beanAge: Int? {
        newestRefill.map { BeanFreshness.daysOffRoast($0.roastDate) }
    }
    
    public var amount: Double {
        newestRefill?.amount ?? 0
    }

    // Stored as a raw string; unknown values fall back to medium, as in the edit form.
    public var roast: RoastCategory {
        RoastCategory(rawValue: roastCategory) ?? .medium
    }
}

extension Coffee: SearchableModel {
    public static func search(for term: String) -> Predicate<Coffee>? {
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

public enum RoastCategory: String, Codable, CaseIterable {
    case light, medium, dark
}
