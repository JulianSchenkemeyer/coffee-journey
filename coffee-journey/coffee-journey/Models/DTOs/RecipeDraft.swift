//
//  RecipeDraft.swift
//  coffee-journey
//


/// The values of the recipe forms while they are being edited.
struct RecipeDraft {
    var brewer: Equipment?
    var grinder: Equipment?
    var temperature = RecipeConstants.Temperature.defaultValue
    var grindSetting = RecipeConstants.GrindSetting.defaultValue
    var extractionTime = RecipeConstants.ExtractionTime.defaultValue
    var amountBeans = RecipeConstants.Beans.defaultValue
    var output = RecipeConstants.Output.defaultValue

    /// Whether brewer and grinder are selected. Says nothing about duplicates.
    var isComplete: Bool { brewer != nil && grinder != nil }

    /// Whether `coffee` already has a recipe for the selected brewer and grinder.
    func isDuplicate(in coffee: Coffee) -> Bool {
        guard let brewer, let grinder else { return false }
        return coffee.hasRecipe(brewer: brewer, grinder: grinder)
    }

    /// nil until a brewer and a grinder are selected.
    func createRequest(for coffee: Coffee) -> CreateRecipeRequest? {
        guard let brewer, let grinder else { return nil }
        return CreateRecipeRequest(grinder: grinder, brewer: brewer, coffee: coffee, temperature: temperature,
                                   grindSetting: grindSetting, extractionTime: extractionTime,
                                   amountBeans: amountBeans, output: output)
    }

    func updateRequest(for recipe: Recipe) -> UpdateRecipeRequest {
        UpdateRecipeRequest(changing: recipe, temperature: temperature, grindSetting: grindSetting,
                            extractionTime: extractionTime, amountBeans: amountBeans, output: output)
    }
}

extension RecipeDraft {
    /// Starts with the values `recipe` currently suggests.
    init(recipe: Recipe) {
        self.init(brewer: recipe.brewer, grinder: recipe.grinder, temperature: recipe.temperature,
                  grindSetting: recipe.grindSetting, extractionTime: recipe.extractionTime,
                  amountBeans: recipe.amountBeans, output: recipe.output)
    }
}
