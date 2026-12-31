//
//  EquipmentRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 30.10.25.
//

import Foundation


/// The values for creating or updating equipment.
public struct EquipmentRequest {
    let name: String
    let brand: String
    let type: EquipmentType
    let notes: String
    var grinderOptions: GrinderOptions? = nil
}
