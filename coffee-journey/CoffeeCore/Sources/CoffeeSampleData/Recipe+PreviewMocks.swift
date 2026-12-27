//
//  Recipe+PreviewMocks.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 02.02.26.
//

#if DEBUG
// The mocks set properties that only `CoffeeCore` can change.
@testable import CoffeeCore


extension Recipe {
    @MainActor
    public struct Mock {
        public static let espresso = Recipe(temperature: 94, grindSetting: 10, extractionTime: 33, input: 18.4, output: 37.3, brewer: Equipment.Mock.picopresso, grinder: Equipment.Mock.c40)
        public static let espressoUsed = Recipe(minTemperature: 92, maxTemperature: 96, minGrindSetting: 9, maxGrindSetting: 11, minExtractionTime: 30, maxExtractionTime: 36, minBeans: 18.2, maxBeans: 18.6, minOutput: 37.0, maxOutput: 37.6, brewer: Equipment.Mock.picopresso, grinder: Equipment.Mock.c40)
        public static var espressoEquipment: Recipe {
            let espresso = Recipe(temperature: 94, grindSetting: 10, extractionTime: 33, input: 18.4, output: 37.3)
            espresso.grinder = Equipment(name: "C40", brand: "Commandante", type: EquipmentType.grinder.rawValue, notes: "")
            espresso.brewer = Equipment(name: "Picopresso", brand: "Wacaco", type: EquipmentType.machine.rawValue, notes: "")
            
            return espresso
        }

        public static let turbo = Recipe(temperature: 94, grindSetting: 14, extractionTime: 20, input: 18.3, output: 36.5, brewer: Equipment.Mock.leverMachine, grinder: Equipment.Mock.c40)
        public static let turboUsed = Recipe(minTemperature: 93, maxTemperature: 95, minGrindSetting: 13, maxGrindSetting: 15, minExtractionTime: 18, maxExtractionTime: 22, minBeans: 18.0, maxBeans: 18.6, minOutput: 36.8, maxOutput: 37.4, brewer: Equipment.Mock.leverMachine, grinder: Equipment.Mock.c40)
                                       
        public static let allNew = [espresso, turbo]
        public static let allUsed = [espressoUsed, turboUsed]
        
        public static let all: [Recipe] = allNew + allUsed + [espressoEquipment]
    }
}
#endif
