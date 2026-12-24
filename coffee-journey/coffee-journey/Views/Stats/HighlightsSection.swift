//
//  HighlightsSection.swift
//  coffee-journey
//

import SwiftUI
import SwiftData


/// The headline facts of the period in an even grid. The caller picks the column count
/// from the available width, so every row is full: 2 on a phone, 3 or 6 on wider displays.
struct HighlightsSection: View {
    let stats: BrewStatistics
    var columns = 2

    private let missingValue = Text(verbatim: "–")

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: columns),
                  spacing: 12) {
            HighlightCard(title: "Brews", symbol: CJSymbol.Stats.brews,
                          value: Text(StatsFormat.count(stats.brewCount)))
            HighlightCard(title: "Brews per Day", symbol: CJSymbol.Stats.brewsPerDay,
                          value: Text(stats.rhythm.brewsPerDay, format: .number.precision(.fractionLength(0...1))))
            HighlightCard(title: "Beans Used", symbol: CJSymbol.Stats.beansUsed,
                          value: Text(StatsFormat.mass(grams: stats.consumption.gramsBrewed)))
            HighlightCard(title: "Avg. Dose", symbol: CJSymbol.Stats.averageDose,
                          value: stats.consumption.averageDose.map { Text(StatsFormat.mass(grams: $0, gramDigits: 0...1)) } ?? missingValue)
            HighlightCard(title: "Thumbs Up", symbol: CJSymbol.Stats.thumbsUp,
                          value: stats.quality.thumbsUpRate.map { Text($0, format: .percent.precision(.fractionLength(0))) } ?? missingValue)
            HighlightCard(title: "Avg. Ratio", symbol: CJSymbol.Stats.ratio,
                          value: stats.quality.averageRatio.map { Text("1:\($0.formatted(.number.precision(.fractionLength(1))))") } ?? missingValue)
        }
    }
}


/// One headline fact: an icon and label above a large value.
private struct HighlightCard: View {
    let title: LocalizedStringKey
    let symbol: String
    let value: Text

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .labelStyle(HighlightLabelStyle())
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            value
                .font(.system(.title, design: .rounded, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}


/// Tints only the icon, so the label stays in the secondary text color.
private struct HighlightLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon
                .foregroundStyle(Color.accentColor)
            configuration.title
        }
    }
}


#Preview(traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var brews: [Brew]
    @Previewable @Query var refills: [Refill]

    ScrollView {
        HighlightsSection(stats: BrewStatistics(brews: brews, refills: refills, period: .all))
            .padding(24)
    }
}
