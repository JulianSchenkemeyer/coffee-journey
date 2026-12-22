//
//  RangeBar.swift
//  coffee-journey
//

import SwiftUI


// A recipe parameter's min…max range and target, as text and as a bar.
struct RangeBar<F: FormatStyle>: View where F.FormatInput == Double, F.FormatOutput == String {
    let label: LocalizedStringKey
    let symbol: String
    let bounds: ClosedRange<Double>
    let min: Double
    let max: Double
    let target: Double
    let format: F
    var unit: String?
    // A brew just widened this range; shows sparkles next to the value until the page is left.
    var isNewSweetSpot = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isCalibrated: Bool { min == max }

    // Zoomed around the recipe so narrow ranges stay visible, but never past `bounds`.
    private var visibleRange: ClosedRange<Double> {
        let padding = Swift.max(max - min, (bounds.upperBound - bounds.lowerBound) * 0.05)
        return Swift.max(bounds.lowerBound, min - padding)...Swift.min(bounds.upperBound, max + padding)
    }

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            // Not a GridRow, so it spans the whole Grid width.
            VStack(alignment: .leading, spacing: 6) {
                Label(label, systemImage: symbol)
                    .accessibilityHidden(true)
                valueLabel
                    .accessibilityHidden(true)
                RangeBarTrack(min: fraction(of: min), max: fraction(of: max), target: fraction(of: target))
                    .accessibilityElement()
                    .accessibilityLabel(label)
                    .accessibilityValue(accessibilityValue)
            }
            .sweetSpotRow(symbol, isActive: isNewSweetSpot)
        } else {
            // VoiceOver reads the whole row from the track; label and value cells are hidden.
            // Each cell reports its bounds so the grid can wash the whole row in one shape.
            GridRow {
                Label(label, systemImage: symbol)
                    .accessibilityHidden(true)
                    .sweetSpotRow(symbol, isActive: isNewSweetSpot)
                RangeBarTrack(min: fraction(of: min), max: fraction(of: max), target: fraction(of: target))
                    .accessibilityElement()
                    .accessibilityLabel(label)
                    .accessibilityValue(accessibilityValue)
                    .sweetSpotRow(symbol, isActive: isNewSweetSpot)
                valueLabel
                    .fixedSize()
                    .accessibilityHidden(true)
                    .gridColumnAlignment(.trailing)
                    .sweetSpotRow(symbol, isActive: isNewSweetSpot)
            }
        }
    }

    private var valueLabel: some View {
        HStack(spacing: 4) {
            if isNewSweetSpot {
                Image(systemName: CJSymbol.Freshness.peak)
                    .foregroundStyle(.yellow)
                    .transition(.symbolEffect(.appear))
            }
            Text(valueText)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        // Waits for the brew sheet to clear so the sparkles appear in view; none under Reduce Motion.
        .shelfValueAnimation(value: isNewSweetSpot)
    }

    // "18.2–18.6 g", or "18.4 g" once calibrated
    private var valueText: String {
        let text = isCalibrated ? format.format(target) : "\(format.format(min))–\(format.format(max))"
        guard let unit else { return text }
        return "\(text)\u{00A0}\(unit)"
    }

    private var accessibilityValue: String {
        let value = isCalibrated
            ? formatted(target)
            : String(localized: "\(formatted(min)) to \(formatted(max)), target \(formatted(target))")
        guard isNewSweetSpot else { return value }
        return String(localized: "\(value), new sweet spot")
    }

    private func formatted(_ value: Double) -> String {
        let text = format.format(value)
        guard let unit else { return text }
        return "\(text) \(unit)"
    }

    // Where `value` sits in `visibleRange`, from 0 to 1.
    private func fraction(of value: Double) -> Double {
        let range = visibleRange
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0.5 }
        let clamped = Swift.min(Swift.max(value, range.lowerBound), range.upperBound)
        return (clamped - range.lowerBound) / span
    }
}


// Track, min…max band and target marker. Positions are fractions of the track width.
private struct RangeBarTrack: View {
    let min: Double
    let max: Double
    let target: Double

    @ScaledMetric private var markerHeight: CGFloat = 14
    @ScaledMetric private var markerWidth: CGFloat = 3

    var body: some View {
        Canvas { context, size in
            let trackHeight = markerHeight / 2
            let trackWidth = size.width - markerWidth
            let trackY = (size.height - trackHeight) / 2
            // Inset by half a marker so the marker stays inside the canvas at either end.
            let x = { (fraction: Double) in markerWidth / 2 + trackWidth * fraction }

            let track = CGRect(x: x(0), y: trackY, width: trackWidth, height: trackHeight)
            context.fill(Capsule().path(in: track), with: .style(.quaternary))

            if min != max {
                let band = CGRect(x: x(min), y: trackY, width: x(max) - x(min), height: trackHeight)
                context.fill(Capsule().path(in: band), with: .color(.accentColor.opacity(0.4)))
            }

            // A slim marker rather than a dot, so a narrow band stays visible on both sides of it.
            let marker = CGRect(x: x(target) - markerWidth / 2, y: 0, width: markerWidth, height: size.height)
            context.fill(Capsule().path(in: marker), with: .color(.accentColor))
        }
        .frame(minWidth: 60)
        .frame(height: markerHeight)
    }
}


#Preview(traits: .modifier(SampleDataModifier())) {
    let oneDecimal = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1))
    let whole = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0))

    @MainActor @ViewBuilder func rangeBars(for recipe: Recipe) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            RangeBar(label: "Beans", symbol: CJSymbol.BrewParameter.coffee, bounds: RecipeConstants.Beans.range,
                     min: recipe.minAmountBeans, max: recipe.maxAmountBeans, target: recipe.amountBeans,
                     format: oneDecimal, unit: RecipeConstants.Beans.unit)
            RangeBar(label: "Grind", symbol: CJSymbol.BrewParameter.grind, bounds: RecipeConstants.GrindSetting.range,
                     min: recipe.minGrindSetting, max: recipe.maxGrindSetting, target: recipe.grindSetting,
                     format: .number.precision(.fractionLength(recipe.grindFractionDigits)))
            RangeBar(label: "Temp", symbol: CJSymbol.BrewParameter.temperature,
                     bounds: Double(RecipeConstants.Temperature.range.lowerBound)...Double(RecipeConstants.Temperature.range.upperBound),
                     min: Double(recipe.minTemperature), max: Double(recipe.maxTemperature), target: Double(recipe.temperature),
                     format: whole, unit: RecipeConstants.Temperature.unit)
            RangeBar(label: "Time", symbol: CJSymbol.BrewParameter.time,
                     bounds: Double(RecipeConstants.ExtractionTime.range.lowerBound)...Double(RecipeConstants.ExtractionTime.range.upperBound),
                     min: Double(recipe.minExtractionTime), max: Double(recipe.maxExtractionTime), target: Double(recipe.extractionTime),
                     format: whole, unit: RecipeConstants.ExtractionTime.unit)
            RangeBar(label: "Output", symbol: CJSymbol.BrewParameter.output, bounds: RecipeConstants.Output.range,
                     min: recipe.minOutput, max: recipe.maxOutput, target: recipe.output,
                     format: oneDecimal, unit: RecipeConstants.Output.unit)
        }
    }

    return Form {
        Section("Dialing In") {
            rangeBars(for: .Mock.espressoUsed)
        }
        Section("Calibrated") {
            rangeBars(for: .Mock.espresso)
        }
        Section("New Sweet Spot") {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                RangeBar(label: "Grind", symbol: CJSymbol.BrewParameter.grind, bounds: RecipeConstants.GrindSetting.range,
                         min: 9, max: 12, target: 10.5, format: whole, isNewSweetSpot: true)
                RangeBar(label: "Temp", symbol: CJSymbol.BrewParameter.temperature,
                         bounds: Double(RecipeConstants.Temperature.range.lowerBound)...Double(RecipeConstants.Temperature.range.upperBound),
                         min: 92, max: 96, target: 94, format: whole, unit: RecipeConstants.Temperature.unit)
            }
            .sweetSpotWash()
        }
    }
}
