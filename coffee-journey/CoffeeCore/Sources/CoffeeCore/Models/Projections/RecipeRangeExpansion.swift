//
//  RecipeRangeExpansion.swift
//  coffee-journey
//

import Foundation

// The recipe ranges a thumbs-up brew widened. Empty when the brew stayed inside every range,
// and always empty for a thumbs-down brew.
public struct RecipeRangeExpansion: Equatable {
    public enum Parameter: CaseIterable, Hashable {
        case amountBeans
        case grindSetting
        case temperature
        case extractionTime
        case output
    }

    // Settings picked before brewing. Output and extraction time are measured results that
    // drift a little on almost every shot, so widening only those isn't a new sweet spot.
    public static let dialedParameters: Set<Parameter> = [.amountBeans, .grindSetting, .temperature]

    public static let none = RecipeRangeExpansion(parameters: [])

    public let parameters: Set<Parameter>

    public init(parameters: Set<Parameter>) {
        self.parameters = parameters
    }

    public var sweetSpotParameters: Set<Parameter> {
        parameters.intersection(Self.dialedParameters)
    }

    public var isNewSweetSpot: Bool {
        !sweetSpotParameters.isEmpty
    }
}
