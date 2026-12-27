//
//  RecipeRow.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI
#if DEBUG
import CoffeeSampleData
#endif


struct RecipeRow: View {
    @Environment(\.sweetSpotTracker) private var sweetSpotTracker

    let recipe: Recipe

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(recipe.equipmentPairName)
                // A hint that the recipe page has a new sweet spot to show; cleared once it's seen there.
                if isNewSweetSpot {
                    Image(systemName: CJSymbol.Freshness.peak)
                        .font(.subheadline)
                        .foregroundStyle(.yellow)
                        .transition(.symbolEffect(.appear))
                        .accessibilityLabel("New sweet spot")
                }
            }
            .animationAfterSheet(value: isNewSweetSpot)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var isNewSweetSpot: Bool {
        !sweetSpotTracker.newSweetSpots(for: recipe).isEmpty
    }

    // e.g. "18 g → 36 g · 1:2.0 · 94 °C · 30 s"
    private var subtitle: String {
        let summary = BrewSummary(recipe: recipe)
        let amount = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...1))

        var parts = ["\(summary.amountCoffee.formatted(amount))\u{00A0}\(RecipeConstants.Beans.unit) → \(summary.output.formatted(amount))\u{00A0}\(RecipeConstants.Output.unit)"]
        if let ratio = summary.ratio {
            parts.append("1:\(ratio.formatted(.number.precision(.fractionLength(1))))")
        }
        parts.append("\(summary.temperature.formatted(.number))\u{00A0}\(RecipeConstants.Temperature.unit)")
        parts.append("\(summary.extractionTime.formatted(.number))\u{00A0}\(RecipeConstants.ExtractionTime.unit)")

        return parts.joined(separator: " · ")
    }
}


#if DEBUG

#Preview(traits: .sampleData) {
    List {
        RecipeRow(recipe: .Mock.espressoUsed)
        RecipeRow(recipe: .Mock.espresso)
        RecipeRow(recipe: Recipe(temperature: 94, grindSetting: 10, extractionTime: 33, input: 18.4, output: 37.3))
    }
}

#Preview("New Sweet Spot", traits: .sampleData) {
    let tracker = SweetSpotTracker()
    tracker.record(RecipeRangeExpansion(parameters: [.grindSetting]), for: .Mock.espressoUsed)

    return List {
        RecipeRow(recipe: .Mock.espressoUsed)
        RecipeRow(recipe: .Mock.espresso)
    }
    .environment(\.sweetSpotTracker, tracker)
}

#endif
