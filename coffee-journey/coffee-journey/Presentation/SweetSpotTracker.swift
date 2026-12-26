//
//  SweetSpotTracker.swift
//  coffee-journey
//

import CoffeeCore
import SwiftData
import SwiftUI


/// Remembers which recipe ranges a brew just widened, until the recipe page has been seen.
/// In memory only on purpose: after a relaunch the brew is no longer fresh enough to celebrate.
@Observable class SweetSpotTracker {
    private var newSweetSpots: [PersistentIdentifier: Set<RecipeRangeExpansion.Parameter>] = [:]

    func record(_ expansion: RecipeRangeExpansion, for recipe: Recipe) {
        guard expansion.isNewSweetSpot else { return }
        newSweetSpots[recipe.persistentModelID, default: []].formUnion(expansion.sweetSpotParameters)
    }

    func newSweetSpots(for recipe: Recipe) -> Set<RecipeRangeExpansion.Parameter> {
        newSweetSpots[recipe.persistentModelID] ?? []
    }

    func markSeen(_ recipe: Recipe) {
        newSweetSpots[recipe.persistentModelID] = nil
    }
}

// Environment key
private struct SweetSpotTrackerKey: EnvironmentKey {
    static let defaultValue = SweetSpotTracker()
}

extension EnvironmentValues {
    var sweetSpotTracker: SweetSpotTracker {
        get { self[SweetSpotTrackerKey.self] }
        set { self[SweetSpotTrackerKey.self] = newValue }
    }
}
