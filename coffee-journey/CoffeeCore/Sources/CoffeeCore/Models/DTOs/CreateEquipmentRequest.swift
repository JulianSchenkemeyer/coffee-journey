//
//  CreateEquipmentRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 30.10.25.
//

import Foundation


public struct CreateEquipmentRequest {
    let name: String
    let brand: String
    let type: EquipmentType
    let notes: String
    var grinderOptions: GrinderOptions? = nil

    public init(
        name: String,
        brand: String,
        type: EquipmentType,
        notes: String,
        grinderOptions: GrinderOptions? = nil
    ) {
        self.name = name
        self.brand = brand
        self.type = type
        self.notes = notes
        self.grinderOptions = grinderOptions
    }
}

