//
//  BrewSummary.swift
//  coffee-journey
//

// The brew parameters and their derived metrics, for a recorded Brew or for one
// still being composed in the brew form.
public struct BrewSummary {
    public let amountCoffee: Double
    public let grindSetting: Double
    public let temperature: Int
    public let extractionTime: Int
    public let output: Double

    public init(
        amountCoffee: Double,
        grindSetting: Double,
        temperature: Int,
        extractionTime: Int,
        output: Double
    ) {
        self.amountCoffee = amountCoffee
        self.grindSetting = grindSetting
        self.temperature = temperature
        self.extractionTime = extractionTime
        self.output = output
    }

    public var ratio: Double? {
        guard amountCoffee > 0 else { return nil }
        return output / amountCoffee
    }

    public var flowRate: Double? {
        guard extractionTime > 0 else { return nil }
        return output / Double(extractionTime)
    }
}


extension BrewSummary {
    public init(brew: Brew) {
        self.init(
            amountCoffee: brew.amountCoffee,
            grindSetting: brew.grindSetting,
            temperature: brew.temperature,
            extractionTime: brew.extractionTime,
            output: brew.output
        )
    }
}


extension BrewSummary {
    public init(recipe: Recipe) {
        self.init(
            amountCoffee: recipe.amountBeans,
            grindSetting: recipe.grindSetting,
            temperature: recipe.temperature,
            extractionTime: recipe.extractionTime,
            output: recipe.output
        )
    }
}
