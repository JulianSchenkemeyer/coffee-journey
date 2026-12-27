//
//  Recipe+PreviewMocks.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 02.02.26.
//

import CoffeeCore


extension Recipe {
    @MainActor
    public struct Mock {
        public static let espresso = Recipe(temperature: 94, grindSetting: 10, extractionTime: 33, input: 18.4, output: 37.3, brewer: Equipment.Mock.picopresso, grinder: Equipment.Mock.c40)
        public static let espressoUsed = Recipe(minTemperature: 92, maxTemperature: 96, minGrindSetting: 9, maxGrindSetting: 11, minExtractionTime: 30, maxExtractionTime: 36, minBeans: 18.2, maxBeans: 18.6, minOutput: 37.0, maxOutput: 37.6, brewer: Equipment.Mock.picopresso, grinder: Equipment.Mock.c40)
    }
}
