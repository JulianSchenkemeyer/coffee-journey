//
//  BrewDraft.swift
//  coffee-journey
//


/// The values of the brew form while they are being edited.
public struct BrewDraft {
    public var recipe: Recipe?
    public var amountCoffee: Double
    public var grindSetting: Double
    public var temperature: Int
    public var extractionTime: Int
    public var output: Double
    public var taste: Double
    public var clarity: Double

    /// Starts with the values `recipe` currently suggests, or with the defaults when none is given.
    public init(recipe: Recipe? = nil) {
        self.recipe = recipe
        amountCoffee = RecipeConstants.Beans.defaultValue
        grindSetting = RecipeConstants.GrindSetting.defaultValue
        temperature = RecipeConstants.Temperature.defaultValue
        extractionTime = RecipeConstants.ExtractionTime.defaultValue
        output = RecipeConstants.Output.defaultValue
        taste = RecipeConstants.Taste.defaultValue
        clarity = RecipeConstants.Clarity.defaultValue
        takeOverRecipeValues()
    }

    /// Replaces the parameters with the values the selected recipe suggests. Taste and clarity stay.
    public mutating func takeOverRecipeValues() {
        guard let recipe else { return }
        amountCoffee = recipe.amountBeans
        grindSetting = recipe.grindSetting
        temperature = recipe.temperature
        extractionTime = recipe.extractionTime
        output = recipe.output
    }

    /// Whether a recipe is selected.
    public var isComplete: Bool { recipe != nil }

    /// nil until a recipe is selected.
    public func request(for coffee: Coffee, rating: BrewRating) -> BrewRequest? {
        guard let recipe else { return nil }
        return BrewRequest(coffee: coffee, recipe: recipe, amountCoffee: amountCoffee, grindSetting: grindSetting,
                           temperature: temperature, extractionTime: extractionTime, output: output,
                           taste: Int(taste), clarity: Int(clarity), rating: rating)
    }
}
