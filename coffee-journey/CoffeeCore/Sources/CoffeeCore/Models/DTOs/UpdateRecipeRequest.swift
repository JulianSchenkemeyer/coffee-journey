//
//  UpdateRecipeRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 05.03.26.
//

/// New values for a recipe. `nil` leaves the recipe's range untouched.
/// Brewer and grinder are missing on purpose: they are fixed once a recipe exists.
public struct UpdateRecipeRequest {
    public var temperature: Int?
    public var grindSetting: Double?
    public var extractionTime: Int?
    public var amountBeans: Double?
    public var output: Double?
}

extension UpdateRecipeRequest {
    /// Keeps only the values that differ from what `recipe` currently suggests.
    public init(
        changing recipe: Recipe,
        temperature: Int,
        grindSetting: Double,
        extractionTime: Int,
        amountBeans: Double,
        output: Double
    ) {
        // Steppers add up rounding errors, so stepping up and back down may not return the exact same number.
        func changed(_ value: Double, from current: Double) -> Double? {
            let value = value.roundTo(places: 1)
            return value == current.roundTo(places: 1) ? nil : value
        }

        self.init(
            temperature: temperature == recipe.temperature ? nil : temperature,
            grindSetting: changed(grindSetting, from: recipe.grindSetting),
            extractionTime: extractionTime == recipe.extractionTime ? nil : extractionTime,
            amountBeans: changed(amountBeans, from: recipe.amountBeans),
            output: changed(output, from: recipe.output)
        )
    }
}
