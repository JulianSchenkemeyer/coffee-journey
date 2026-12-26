//
//  RecipeModel.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 23.11.25.
//

import Foundation
import SwiftData

public enum BrewRating: String, Codable, CustomStringConvertible {
    case thumbsUp = "Good"
    case thumbsDown = "Bad"
    
    public var description: String { self.rawValue }
}

public enum BrewTaste: Int, CaseIterable, CustomStringConvertible {
    case sour = 1
    case bright = 2
    case balanced = 3
    case dry = 4
    case bitter = 5
    
    public var description: String {
        switch self {
        case .sour: "Sour"
        case .bright: "Bright"
        case .balanced: "Balanced"
        case .dry: "Dry"
        case .bitter: "Bitter"
        }
    }
}

public enum BrewClarity: Int, CaseIterable, CustomStringConvertible {
    case flat = 1
    case soft = 2
    case clean = 3
    case sharp = 4
    case harsh = 5
    
    public var description: String {
        switch self {
        case .flat: "Flat / Muted"
        case .soft: "Soft"
        case .clean: "Clean"
        case .sharp: "Sharp"
        case .harsh: "Harsh / Burnt"
        }
    }
}

public typealias Brew = SchemaV6.Brew


extension Brew {
    public var tasteDescription: BrewTaste {
        BrewTaste(rawValue: taste) ?? .balanced
    }
    
    // nil for brews saved before clarity was rated.
    public var clarityDescription: BrewClarity? {
        clarity.flatMap(BrewClarity.init(rawValue:))
    }
    
    public var rating: BrewRating {
        BrewRating(rawValue: ratingString) ?? .thumbsUp
    }
    
    // Falls back to whole numbers once the recipe is deleted (`recipe` is nullified).
    public var grindFractionDigits: Int { recipe?.grindFractionDigits ?? 0 }
}
