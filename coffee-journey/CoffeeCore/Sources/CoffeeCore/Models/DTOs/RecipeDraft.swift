//
//  RecipeDraft.swift
//  coffee-journey
//


/// The values of the recipe forms while they are being edited.
public struct RecipeDraft {
    public var brewer: Equipment?
    public var grinder: Equipment?
    public var temperature = RecipeConstants.Temperature.defaultValue
    public var grindSetting = RecipeConstants.GrindSetting.defaultValue
    public var extractionTime = RecipeConstants.ExtractionTime.defaultValue
    public var amountBeans = RecipeConstants.Beans.defaultValue
    public var output = RecipeConstants.Output.defaultValue

    public init(
        brewer: Equipment? = nil,
        grinder: Equipment? = nil,
        temperature: Int = RecipeConstants.Temperature.defaultValue,
        grindSetting: Double = RecipeConstants.GrindSetting.defaultValue,
        extractionTime: Int = RecipeConstants.ExtractionTime.defaultValue,
        amountBeans: Double = RecipeConstants.Beans.defaultValue,
        output: Double = RecipeConstants.Output.defaultValue
    ) {
        self.brewer = brewer
        self.grinder = grinder
        self.temperature = temperature
        self.grindSetting = grindSetting
        self.extractionTime = extractionTime
        self.amountBeans = amountBeans
        self.output = output
    }

    /// Whether brewer and grinder are selected. Says nothing about duplicates.
    public var isComplete: Bool { brewer != nil && grinder != nil }

    /// Whether `coffee` already has a recipe for the selected brewer and grinder.
    public func isDuplicate(in coffee: Coffee) -> Bool {
        guard let brewer, let grinder else { return false }
        return coffee.hasRecipe(brewer: brewer, grinder: grinder)
    }

    /// nil until a brewer and a grinder are selected.
    public func createRequest(for coffee: Coffee) -> CreateRecipeRequest? {
        guard let brewer, let grinder else { return nil }
        return CreateRecipeRequest(grinder: grinder, brewer: brewer, coffee: coffee, temperature: temperature,
                                   grindSetting: grindSetting, extractionTime: extractionTime,
                                   amountBeans: amountBeans, output: output)
    }

    public func updateRequest(for recipe: Recipe) -> UpdateRecipeRequest {
        UpdateRecipeRequest(changing: recipe, temperature: temperature, grindSetting: grindSetting,
                            extractionTime: extractionTime, amountBeans: amountBeans, output: output)
    }
}

extension RecipeDraft {
    /// Starts with the values `recipe` currently suggests.
    public init(recipe: Recipe) {
        self.init(brewer: recipe.brewer, grinder: recipe.grinder, temperature: recipe.temperature,
                  grindSetting: recipe.grindSetting, extractionTime: recipe.extractionTime,
                  amountBeans: recipe.amountBeans, output: recipe.output)
    }
}
