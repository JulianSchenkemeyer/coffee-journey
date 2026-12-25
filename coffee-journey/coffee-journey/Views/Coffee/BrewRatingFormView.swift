//
//  BrewRatingFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.06.26.
//

import SwiftUI
import SwiftData


struct BrewRatingFormView: View {
    let recipe: Recipe
    let usedCoffee: Double
    let grindSetting: Double
    let temperature: Int
    let extractionTime: Int
    let output: Double

    @Binding var taste: Double
    @Binding var clarity: Double

    var body: some View {
        Form {
            Section("Summary") {
                BrewSummaryGrid(summary: BrewSummary(
                    amountCoffee: usedCoffee,
                    grindSetting: grindSetting,
                    temperature: temperature,
                    extractionTime: extractionTime,
                    output: output
                ), grindFractionDigits: recipe.grindFractionDigits)
            }

            Section("Rating") {
                RatingSlider(
                    title: "Taste",
                    level: BrewTaste(rawValue: Int(taste))?.description ?? "",
                    value: $taste,
                    range: RecipeConstants.Taste.range,
                    step: RecipeConstants.Taste.step,
                    neutralValue: RecipeConstants.Taste.defaultValue,
                    minimumLabel: "Sour",
                    maximumLabel: "Bitter"
                )

                RatingSlider(
                    title: "Clarity",
                    level: BrewClarity(rawValue: Int(clarity))?.description ?? "",
                    value: $clarity,
                    range: RecipeConstants.Clarity.range,
                    step: RecipeConstants.Clarity.step,
                    neutralValue: RecipeConstants.Clarity.defaultValue,
                    minimumLabel: "Flat",
                    maximumLabel: "Harsh"
                )
            }
        }
    }
}


// A slider between two faults with the best result in the middle, so it fills from `neutralValue`.
private struct RatingSlider: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric private var labelWidth: CGFloat = 55

    let title: LocalizedStringKey
    let level: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let neutralValue: Double
    let minimumLabel: LocalizedStringKey
    let maximumLabel: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // VoiceOver reads the title and level from the slider.
            LabeledContent(title, value: level)
                .accessibilityHidden(true)

            if dynamicTypeSize.isAccessibilitySize {
                // Beside the slider, the labels would leave no room for it.
                Slider(value: $value, in: range, step: step, neutralValue: neutralValue) {
                    Text(title)
                }
                .accessibilityValue(level)

                HStack {
                    Text(minimumLabel)
                    Spacer()
                    Text(maximumLabel)
                }
                .accessibilityHidden(true)
            } else {
                Slider(value: $value, in: range, step: step, neutralValue: neutralValue) {
                    Text(title)
                } minimumValueLabel: {
                    Text(minimumLabel).frame(width: labelWidth, alignment: .leading)
                } maximumValueLabel: {
                    Text(maximumLabel).frame(width: labelWidth, alignment: .trailing)
                }
                .accessibilityValue(level)
            }
        }
    }
}


#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var coffees: [Coffee]
    @Previewable @State var taste = RecipeConstants.Taste.defaultValue
    @Previewable @State var clarity = RecipeConstants.Clarity.defaultValue

    if let coffee = coffees.first, let recipe = coffee.recipes.first {
        BrewRatingFormView(
            recipe: recipe,
            usedCoffee: 18.0,
            grindSetting: 12.0,
            temperature: 96,
            extractionTime: 30,
            output: 36.0,
            taste: $taste,
            clarity: $clarity
        )
    }
}

#endif
