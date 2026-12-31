//
//  EquipmentError.swift
//  coffee-journey
//
import Foundation


nonisolated enum EquipmentError: PresentableError {

    case missingName
    case missingStepTitle
    case typeUsedInRecipes

    var content: (title: String, description: String) {
        switch self {
        case .missingName:
            return (title: "Name missing", description: "Equipment needs a name.")
        case .missingStepTitle:
            return (title: "Step title missing", description: "Every maintenance step needs a title.")
        case .typeUsedInRecipes:
            return (title: "Type can't be changed", description: "Recipes use this equipment, so its type has to stay the same.")
        }
    }
}
