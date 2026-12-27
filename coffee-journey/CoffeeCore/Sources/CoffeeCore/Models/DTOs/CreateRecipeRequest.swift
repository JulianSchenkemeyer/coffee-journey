//
//  CreateRecipeRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 01.02.26.
//

public struct CreateRecipeRequest {
    let grinder: Equipment
    let brewer: Equipment
    
    let coffee: Coffee
    let temperature: Int
    let grindSetting: Double
    let extractionTime: Int
    let amountBeans: Double
    let output: Double
}
