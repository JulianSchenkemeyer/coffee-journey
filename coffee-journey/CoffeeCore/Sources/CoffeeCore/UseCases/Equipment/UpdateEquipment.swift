//
//  UpdateEquipment.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 05.03.26.
//
import Foundation


struct UpdateEquipment {
    let repository: EquipmentRepository

    @discardableResult
    func callAsFunction(equipment: Equipment, request: EquipmentRequest) throws -> Equipment {
        // Checked before anything is changed, so a rejected request leaves the equipment as it was.
        let identity = try EquipmentRules.validIdentity(name: request.name, brand: request.brand)
        guard equipment.selectableTypes.contains(request.type) else {
            throw EquipmentError.typeUsedInRecipes
        }

        equipment.name = identity.name
        equipment.brand = identity.brand
        equipment.typeDescription = request.type.rawValue
        equipment.notes = request.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        equipment.grinderOptions = EquipmentRules.grinderOptions(request.grinderOptions, for: request.type)
        return try repository.update(equipment)
    }
}
