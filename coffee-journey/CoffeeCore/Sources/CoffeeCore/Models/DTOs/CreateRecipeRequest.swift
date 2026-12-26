//
//  CreateRecipeRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 01.02.26.
//

public struct CreateRecipeRequest {
    public let grinder: Equipment
    public let brewer: Equipment
    
    public let coffee: Coffee
    public let temperature: Int
    public let grindSetting: Double
    public let extractionTime: Int
    public let amountBeans: Double
    public let output: Double
}
