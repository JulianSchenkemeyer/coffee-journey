//
//  EquipmentError.swift
//  coffee-journey
//
import Foundation


enum EquipmentError: PresentableError {

    case typeUsedInRecipes

    nonisolated var content: (title: String, description: String) {
        switch self {
        case .typeUsedInRecipes:
            return (title: "Type can't be changed", description: "Recipes use this equipment, so its type has to stay the same.")
        }
    }

    nonisolated var errorDescription: String? {
        content.description
    }
}
