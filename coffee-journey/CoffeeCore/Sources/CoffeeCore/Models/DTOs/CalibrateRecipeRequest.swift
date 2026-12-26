//
//  CalibrateRecipeRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//

public struct CalibrateRecipeRequest {
    public let recipe: Recipe
    
    public let temperature: Int
    public let grindSetting: Double
    public let extractionTime: Int
    public let amountBeans: Double
    public let output: Double

    public init(
        recipe: Recipe,
        temperature: Int,
        grindSetting: Double,
        extractionTime: Int,
        amountBeans: Double,
        output: Double
    ) {
        self.recipe = recipe
        self.temperature = temperature
        self.grindSetting = grindSetting
        self.extractionTime = extractionTime
        self.amountBeans = amountBeans
        self.output = output
    }
}
