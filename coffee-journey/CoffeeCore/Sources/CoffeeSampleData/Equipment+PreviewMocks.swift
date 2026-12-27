//
//  Equipment+PreviewMocks.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 31.10.25.
//

import CoffeeCore


#if DEBUG
extension Equipment {
    @MainActor
    public struct Mock {
        public static let leverMachine = Equipment(name: "Lever Machine", brand: "Generic", type: EquipmentType.machine.rawValue, notes: "")
        public static let kettle = Equipment(name: "Electric Kettle", brand: "Generic", type: EquipmentType.kettle.rawValue, notes: "")
        public static let picopresso = Equipment(name: "Picopresso", brand: "Wacaco", type: EquipmentType.machine.rawValue, notes: "")
        public static let c40 = Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: "")
    }
    
}
#endif
