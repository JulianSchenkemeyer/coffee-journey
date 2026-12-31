//
//  BrewRatingFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.06.26.
//

import CoffeeCore
import SwiftUI


struct BrewRatingFormView: View {
    @Binding var draft: BrewDraft

    var body: some View {
        Form {
            Section("Summary") {
                BrewSummaryGrid(summary: BrewSummary(
                    amountCoffee: draft.amountCoffee,
                    grindSetting: draft.grindSetting,
                    temperature: draft.temperature,
                    extractionTime: draft.extractionTime,
                    output: draft.output
                ), grindFractionDigits: draft.recipe?.grindFractionDigits ?? 0)
            }

            Section("Rating") {
                RatingSlider(
                    title: "Taste",
                    level: BrewTaste(rawValue: Int(draft.taste))?.description ?? "",
                    value: $draft.taste,
                    range: RecipeConstants.Taste.range,
                    step: RecipeConstants.Taste.step,
                    neutralValue: RecipeConstants.Taste.defaultValue,
                    minimumLabel: "Sour",
                    maximumLabel: "Bitter"
                )

                RatingSlider(
                    title: "Clarity",
                    level: BrewClarity(rawValue: Int(draft.clarity))?.description ?? "",
                    value: $draft.clarity,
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


#Preview {
    @Previewable @State var draft = BrewDraft()

    BrewRatingFormView(draft: $draft)
}
