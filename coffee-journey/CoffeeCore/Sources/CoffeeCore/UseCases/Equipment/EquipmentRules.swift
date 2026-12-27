//
//  EquipmentRules.swift
//  coffee-journey
//
import Foundation


/// Checks shared by the use cases that write equipment. Broken ones throw an `EquipmentError`.
enum EquipmentRules {
    /// Returns the trimmed name and brand if the name is filled in.
    static func validIdentity(name: String, brand: String) throws -> (name: String, brand: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw EquipmentError.missingName }
        return (name, brand.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// Only grinders carry options, so retyping a grinder clears them.
    static func grinderOptions(_ options: GrinderOptions?, for type: EquipmentType) -> GrinderOptions? {
        type == .grinder ? options : nil
    }

    /// Returns the steps with trimmed texts if each one has a title.
    static func validSteps(_ steps: [MaintenanceStepData]) throws -> [MaintenanceStepData] {
        try steps.map { step in
            let title = step.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { throw EquipmentError.missingStepTitle }
            return MaintenanceStepData(id: step.id, title: title,
                                       notes: step.notes.trimmingCharacters(in: .whitespacesAndNewlines),
                                       sortOrder: step.sortOrder)
        }
    }
}
