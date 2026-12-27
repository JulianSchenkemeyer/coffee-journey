//
//  BrewParameterFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 20.06.26.
//

import CoffeeCore
import SwiftUI


struct BrewParameterFormView: View {
    let coffee: Coffee

    @Binding var draft: BrewDraft

    private var grinder: Equipment? { draft.recipe?.grinder }
    private var grindStep: Double { grinder?.grindStep ?? RecipeConstants.GrindSetting.steppedStep }
    private var grindDigits: Int { grinder?.grindFractionDigits ?? 0 }

    var body: some View {
        Form {
            Picker("Recipe", selection: $draft.recipe) {
                ForEach(coffee.recipes) { recipe in
                    Text(recipe.equipmentPairName).tag(recipe)
                }
            }
            .onChange(of: draft.recipe) {
                draft.takeOverRecipeValues()
            }

            Section("Preparation") {
                Stepper("Beans: \(draft.amountCoffee, format: .number.precision(.fractionLength(1))) \(RecipeConstants.Beans.unit)",
                        value: $draft.amountCoffee,
                        in: RecipeConstants.Beans.range,
                        step: RecipeConstants.Beans.step)

                Stepper("Grind Setting: \(draft.grindSetting, format: .number.precision(.fractionLength(grindDigits)))",
                        value: $draft.grindSetting,
                        in: RecipeConstants.GrindSetting.range,
                        step: grindStep)
            }

            Section("Process") {
                Stepper("Temperature: \(draft.temperature, format: .number) \(RecipeConstants.Temperature.unit)",
                        value: $draft.temperature,
                        in: RecipeConstants.Temperature.range,
                        step: RecipeConstants.Temperature.step)

                Stepper("Extraction Time: \(draft.extractionTime, format: .number) \(RecipeConstants.ExtractionTime.unit)",
                        value: $draft.extractionTime,
                        in: RecipeConstants.ExtractionTime.range,
                        step: RecipeConstants.ExtractionTime.step)

                Stepper("Output: \(draft.output, format: .number.precision(.fractionLength(1))) \(RecipeConstants.Output.unit)",
                        value: $draft.output,
                        in: RecipeConstants.Output.range,
                        step: RecipeConstants.Output.step)
            }
        }
    }
}
