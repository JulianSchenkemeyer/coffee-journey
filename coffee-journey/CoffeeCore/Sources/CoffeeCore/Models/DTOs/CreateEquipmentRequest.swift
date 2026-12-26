//
//  CreateEquipmentRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 30.10.25.
//

import Foundation


public struct CreateEquipmentRequest {
    public let name: String
    public let brand: String
    public let type: EquipmentType
    public let notes: String
    public var grinderOptions: GrinderOptions? = nil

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

