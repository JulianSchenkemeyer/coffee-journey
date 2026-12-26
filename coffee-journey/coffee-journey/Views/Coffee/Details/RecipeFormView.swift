//
//  RecipeFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//
import Foundation
import SwiftUI
import SwiftData


struct RecipeFormView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.recipeUseCases) private var recipeUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator

    var coffee: Coffee
    var recipe: Recipe?

    @State private var selectedBrewer: Equipment?
    @State private var selectedGrinder: Equipment?
    @State private var temperature: Int
    @State private var grindSetting: Double
    @State private var extractionTime: Int
    @State private var amountBeans: Double
    @State private var output: Double

    init(coffee: Coffee, recipe: Recipe? = nil) {
        self.coffee = coffee
        self.recipe = recipe
        selectedBrewer = recipe?.brewer
        selectedGrinder = recipe?.grinder
        temperature = recipe?.temperature ?? RecipeConstants.Temperature.defaultValue
        grindSetting = recipe?.grindSetting ?? RecipeConstants.GrindSetting.defaultValue
        extractionTime = recipe?.extractionTime ?? RecipeConstants.ExtractionTime.defaultValue
        amountBeans = recipe?.amountBeans ?? RecipeConstants.Beans.defaultValue
        output = recipe?.output ?? RecipeConstants.Output.defaultValue
    }

    var body: some View {
        NavigationStack {
            RecipeFormContent(
                selectedBrewer: $selectedBrewer,
                selectedGrinder: $selectedGrinder,
                temperature: $temperature,
                grindSetting: $grindSetting,
                extractionTime: $extractionTime,
                amountBeans: $amountBeans,
                output: $output,
                isEquipmentFixed: isEditMode,
                isDuplicate: isDuplicate
            )
            .navigationTitle(isEditMode ? "Edit Recipe" : "New Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        sheetCoordinator.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { submit() }
                        .disabled(!isFormValid)
                }
            }
        }
    }

    private var isEditMode: Bool { recipe != nil }

    private var isDuplicate: Bool {
        guard !isEditMode, let selectedBrewer, let selectedGrinder else { return false }
        return coffee.hasRecipe(brewer: selectedBrewer, grinder: selectedGrinder)
    }

    private var isFormValid: Bool {
        selectedBrewer != nil && selectedGrinder != nil && !isDuplicate
    }

    private func submit() {
        guard isFormValid, let selectedBrewer, let selectedGrinder else { return }

        do {
            if let recipe = recipe {
                try updateRecipe(recipe)
            } else {
                try createNewRecipe(brewer: selectedBrewer, grinder: selectedGrinder)
            }
            sheetCoordinator.dismiss()
        } catch {
            alertCoordinator.show(error)
        }
    }

    private func updateRecipe(_ recipe: Recipe) throws {
        let request = UpdateRecipeRequest(
            changing: recipe,
            temperature: temperature,
            grindSetting: grindSetting,
            extractionTime: extractionTime,
            amountBeans: amountBeans,
            output: output
        )
        _ = try recipeUseCases.update(recipe, request)
    }

    private func createNewRecipe(brewer: Equipment, grinder: Equipment) throws {
        let request = CreateRecipeRequest(
            grinder: grinder,
            brewer: brewer,
            coffee: coffee,
            temperature: temperature,
            grindSetting: grindSetting,
            extractionTime: extractionTime,
            amountBeans: amountBeans,
            output: output
        )

        _ = try recipeUseCases.create(request)
    }
}


#if DEBUG

#Preview("Create New Recipe", traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var coffees: [Coffee]
    return RecipeFormView(coffee: coffees.first!)
}

#Preview("Edit Existing Recipe", traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var coffees: [Coffee]
    let coffee = coffees.first!
    return RecipeFormView(coffee: coffee, recipe: coffee.recipes.first!)
}

#endif
