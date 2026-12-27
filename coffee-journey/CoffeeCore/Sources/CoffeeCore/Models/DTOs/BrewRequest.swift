//
//  BrewRequest.swift
//  coffee-journey
//


/// The values for logging a brew. The use case adds the date and the age of the beans.
public struct BrewRequest {
    let coffee: Coffee
    let recipe: Recipe

    let amountCoffee: Double
    let grindSetting: Double
    let temperature: Int
    let extractionTime: Int
    let output: Double
    let taste: Int
    let clarity: Int
    let rating: BrewRating
}
