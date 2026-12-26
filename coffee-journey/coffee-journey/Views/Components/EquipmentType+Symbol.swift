//
//  EquipmentType+Symbol.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI

extension EquipmentType {
    var symbol: String {
        switch self {
        case .machine: CJSymbol.EquipmentType.machine
        case .grinder: CJSymbol.EquipmentType.grinder
        case .kettle: CJSymbol.EquipmentType.kettle
        case .milkFrother: CJSymbol.EquipmentType.milkFrother
        }
    }
}
