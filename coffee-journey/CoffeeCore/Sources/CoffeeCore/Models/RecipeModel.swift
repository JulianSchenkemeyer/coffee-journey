//
//  RecipeModel.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 18.01.26.
//
import Foundation
import SwiftData


public typealias Recipe = SchemaV6.Recipe


extension Recipe {
    public var temperature: Int {
        ((minTemperature + maxTemperature) / 2)
    }
    
    public var grindSetting: Double {
        let average = (minGrindSetting + maxGrindSetting) / 2
        return grinder?.isStepless == true ? average.roundTo(places: 1) : average.rounded()
    }
    
    public var grindFractionDigits: Int { grinder?.grindFractionDigits ?? 0 }
    
    public var extractionTime: Int {
        (minExtractionTime + maxExtractionTime) / 2
    }
    
    public var amountBeans: Double {
        ((minAmountBeans + maxAmountBeans) / 2).roundTo(places: 1)
    }
    
    public var output: Double {
        ((minOutput + maxOutput) / 2).roundTo(places: 1)
    }
    
    public convenience init(
        temperature: Int,
        grindSetting: Double,
        extractionTime: Int,
        input: Double,
        output: Double,
        brewer: Equipment? = nil,
        grinder: Equipment? = nil
    ) {
        self.init(
            minTemperature: temperature,
            maxTemperature: temperature,
            minGrindSetting: grindSetting,
            maxGrindSetting: grindSetting,
            minExtractionTime: extractionTime,
            maxExtractionTime: extractionTime,
            minBeans: input,
            maxBeans: input,
            minOutput: output,
            maxOutput: output,
            brewer: brewer,
            grinder: grinder
        )
    }

    // For sample data, which can't set `lastUsed` in release builds.
    package convenience init(
        temperature: Int,
        grindSetting: Double,
        extractionTime: Int,
        input: Double,
        output: Double,
        brewer: Equipment? = nil,
        grinder: Equipment? = nil,
        lastUsed: Date
    ) {
        self.init(
            temperature: temperature,
            grindSetting: grindSetting,
            extractionTime: extractionTime,
            input: input,
            output: output,
            brewer: brewer,
            grinder: grinder
        )
        self.lastUsed = lastUsed
    }
}
