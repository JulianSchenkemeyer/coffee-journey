//
//  GrindSettingsSection.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI
import SwiftData


/// The grind settings that worked for the coffees brewed most lately, as a starting point for the next bag.
struct GrindSettingsSection: View {
    let settings: [EquipmentStatistics.CoffeeGrindSettings]
    let fractionDigits: Int

    var body: some View {
        // All rows share one scale, so the coffees can be compared.
        let values = settings.flatMap { [$0.latest] + ($0.goodRange.map { [$0.lowerBound, $0.upperBound] } ?? []) }
        let scale = (values.min() ?? 0)...(values.max() ?? 0)

        StatsSection(title: "Grind Settings", subtitle: "Your most brewed coffees of the last six months. The band shows settings you rated thumbs up, the line your latest brew.") {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(settings) { item in
                    GrindSettingsRow(settings: item, scale: scale, fractionDigits: fractionDigits)
                }

                HStack {
                    Text(scale.lowerBound, format: .number.precision(.fractionLength(fractionDigits)))
                    Spacer()
                    Text(scale.upperBound, format: .number.precision(.fractionLength(fractionDigits)))
                }
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            }
        }
    }
}


private struct GrindSettingsRow: View {
    let settings: EquipmentStatistics.CoffeeGrindSettings
    let scale: ClosedRange<Double>
    let fractionDigits: Int

    /// Added on both sides of the band, so that a single good setting is still visible.
    private static let bandPadding = 0.02

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(settings.coffee.name)
                    .lineLimit(1)
                Spacer(minLength: 12)
                Text(rangeText)
                    .monospacedDigit()
                    .foregroundStyle(settings.goodRange == nil ? .secondary : .primary)
            }
            .font(.subheadline)

            RangeBarTrack(
                min: settings.goodRange.map { max(0, fraction(of: $0.lowerBound) - Self.bandPadding) } ?? 0,
                max: settings.goodRange.map { min(1, fraction(of: $0.upperBound) + Self.bandPadding) } ?? 0,
                target: fraction(of: settings.latest)
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(settings.coffee.name)
        .accessibilityValue(accessibilityValue)
    }

    // "9.4–9.8", or "9.4" if only one setting worked
    private var rangeText: String {
        guard let range = settings.goodRange else { return String(localized: "None yet") }
        guard range.lowerBound < range.upperBound else { return formatted(range.lowerBound) }
        return "\(formatted(range.lowerBound))–\(formatted(range.upperBound))"
    }

    private var accessibilityValue: String {
        let latest = formatted(settings.latest)
        guard let range = settings.goodRange else { return String(localized: "No good setting yet, latest \(latest)") }
        guard range.lowerBound < range.upperBound else { return String(localized: "Good at \(formatted(range.lowerBound)), latest \(latest)") }
        return String(localized: "Good from \(formatted(range.lowerBound)) to \(formatted(range.upperBound)), latest \(latest)")
    }

    private func formatted(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(fractionDigits)))
    }

    // Where `value` sits on the shared scale, from 0 to 1.
    private func fraction(of value: Double) -> Double {
        let span = scale.upperBound - scale.lowerBound
        return span > 0 ? (value - scale.lowerBound) / span : 0.5
    }
}


#Preview(traits: .sampleData) {
    @Previewable @Query(filter: Equipment.isGrinder, sort: \Equipment.name) var grinders: [Equipment]

    ScrollView {
        VStack(spacing: 24) {
            ForEach(grinders) { grinder in
                let settings = EquipmentStatistics(equipment: grinder).grindSettings
                if !settings.isEmpty {
                    GrindSettingsSection(settings: settings, fractionDigits: grinder.grindFractionDigits)
                }
            }
        }
        .padding(24)
    }
}
