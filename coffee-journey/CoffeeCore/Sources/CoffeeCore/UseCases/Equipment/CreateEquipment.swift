//
//  CreateEquipment.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 31.10.25.
//

import Foundation

struct CreateEquipment {
    let repository: EquipmentRepository
    
    @discardableResult
    func callAsFunction(request: EquipmentRequest) throws -> Equipment {
        let identity = try EquipmentRules.validIdentity(name: request.name, brand: request.brand)

        let newEquipment = Equipment(
            name: identity.name,
            brand: identity.brand,
            type: request.type.rawValue,
            notes: request.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            grinderOptions: EquipmentRules.grinderOptions(request.grinderOptions, for: request.type)
        )
        return try repository.create(newEquipment)
    }
}
