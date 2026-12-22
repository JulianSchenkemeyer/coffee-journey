//
//  RecipeRangeExpansion.swift
//  coffee-journey
//

import Foundation

// The recipe ranges a thumbs-up brew widened. Empty when the brew stayed inside every range,
// and always empty for a thumbs-down brew.
struct RecipeRangeExpansion: Equatable {
    enum Parameter: CaseIterable, Hashable {
        case amountBeans
        case grindSetting
        case temperature
        case extractionTime
        case output
    }

    // Settings picked before brewing. Output and extraction time are measured results that
    // drift a little on almost every shot, so widening only those isn't a new sweet spot.
    static let dialedParameters: Set<Parameter> = [.amountBeans, .grindSetting, .temperature]

    static let none = RecipeRangeExpansion(parameters: [])

    let parameters: Set<Parameter>

    var sweetSpotParameters: Set<Parameter> {
        parameters.intersection(Self.dialedParameters)
    }

    var isNewSweetSpot: Bool {
        !sweetSpotParameters.isEmpty
    }
}
