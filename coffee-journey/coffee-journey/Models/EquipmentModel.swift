//
//  EquipmentModel.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 30.10.25.
//

import Foundation
import SwiftData


enum EquipmentType: String, Codable, CaseIterable, CustomStringConvertible {
    case machine = "Espresso Maschine"
    case grinder
    case kettle
    case milkFrother = "Milk Frother"
    
    
    // The raw value is persisted, so its "Maschine" typo is fixed for display only.
    var description: String {
        switch self {
        case .machine: "Espresso Machine"
        default: rawValue
        }
    }
}

typealias Equipment = SchemaV6.Equipment
typealias GrinderOptions = SchemaV6.GrinderOptions


extension Equipment {
    var type: EquipmentType {
        EquipmentType(rawValue: typeDescription) ?? .machine
    }
    
    var isStepless: Bool { grinderOptions?.isStepless ?? false }
    var grindStep: Double { isStepless ? RecipeConstants.GrindSetting.steplessStep : RecipeConstants.GrindSetting.steppedStep }
    var grindFractionDigits: Int { isStepless ? 1 : 0 }
    // A grinder that was stepless before may still store a decimal, which a stepped one can't set.
    var startingGrindSetting: Double {
        let startingPoint = grinderOptions?.startingPoint ?? RecipeConstants.GrindSetting.defaultValue
        return isStepless ? startingPoint : startingPoint.rounded()
    }
}

extension Equipment {
    // Predicates for use with @Query — #Predicate only supports local variable captures
    // on the right-hand side, so these are defined here rather than inline at the call site.
    static var isBrewer: Predicate<Equipment> {
        let type = EquipmentType.machine.rawValue
        return #Predicate<Equipment> { $0.typeDescription == type }
    }

    static var isGrinder: Predicate<Equipment> {
        let type = EquipmentType.grinder.rawValue
        return #Predicate<Equipment> { $0.typeDescription == type }
    }
}

extension Equipment: SearchableModel {
    static func search(for term: String) -> Predicate<Equipment>? {
        let t = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }

        // The stored type differs from the one on screen, so the visible names are matched as well.
        let matchingTypes = EquipmentType.allCases
            .filter { $0.description.localizedStandardContains(t) }
            .map(\.rawValue)
        
        return #Predicate<Equipment> { item in
            if term.isEmpty {
                return true
            } else {
                return item.name.localizedStandardContains(t) || item.brand.localizedStandardContains(t) || item.typeDescription.localizedStandardContains(t) || matchingTypes.contains(item.typeDescription)
            }
        }
    }
}
