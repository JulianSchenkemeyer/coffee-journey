//
//  HighlightsSection.swift
//  coffee-journey
//

import SwiftUI
import SwiftData


/// The headline facts of the period in an even grid. The caller picks the column count
/// from the available width, so every row is full: 2 on a phone, 3 or 6 on wider displays.
/// A row of 6 is two groups of 3, `groupSpacing` apart, so they line up with two columns
/// of sections below. While a vertical fold crosses the grid, the groups move to either
/// side of it, so no card sits in the fold.
struct HighlightsSection: View {
    let stats: BrewStatistics
    var columns = 2
    /// Off when the cards are too narrow for icon and label. A fold always hides them,
    /// so the labels still fit the narrower columns at full size.
    var showsIcons = true
    var groupSpacing: CGFloat = 24

    private static let spacing: CGFloat = 12
    private let missingValue = Text(verbatim: "–")

    /// The active vertical fold within this view, in its own coordinates.
    @State private var fold: CGRect?

    var body: some View {
        let cards = cards(showingIcons: showsIcons && fold == nil)
        Group {
            if fold != nil || columns == cards.count {
                let half = (cards.count + 1) / 2
                FoldSplitLayout(fold: fold, spacing: groupSpacing) {
                    grid(cards[..<half], columns: half)
                    grid(cards[half...], columns: half)
                }
            } else {
                grid(cards[...], columns: columns)
            }
        }
        .onGeometryChange(for: CGRect?.self) { proxy in
            FoldSplitLayout.verticalFold(in: proxy)
        } action: { fold = $0 }
    }

    private func grid(_ cards: ArraySlice<HighlightCard>, columns: Int) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Self.spacing, alignment: .top), count: columns),
                  spacing: Self.spacing) {
            ForEach(cards.indices, id: \.self) { index in
                cards[index]
            }
        }
    }

    private func cards(showingIcons: Bool) -> [HighlightCard] {
        let cards = [
            HighlightCard(title: "Brews", symbol: CJSymbol.Stats.brews,
                          value: Text(StatsFormat.count(stats.brewCount))),
            HighlightCard(title: "Brews per Day", symbol: CJSymbol.Stats.brewsPerDay,
                          value: Text(stats.rhythm.brewsPerDay, format: .number.precision(.fractionLength(0...1)))),
            HighlightCard(title: "Beans Used", symbol: CJSymbol.Stats.beansUsed,
                          value: Text(StatsFormat.mass(grams: stats.consumption.gramsBrewed))),
            HighlightCard(title: "Avg. Dose", symbol: CJSymbol.Stats.averageDose,
                          value: stats.consumption.averageDose.map { Text(StatsFormat.mass(grams: $0, gramDigits: 0...1)) } ?? missingValue),
            HighlightCard(title: "Thumbs Up", symbol: CJSymbol.Stats.thumbsUp,
                          value: stats.quality.thumbsUpRate.map { Text($0, format: .percent.precision(.fractionLength(0))) } ?? missingValue),
            HighlightCard(title: "Avg. Ratio", symbol: CJSymbol.Stats.ratio,
                          value: stats.quality.averageRatio.map { Text("1:\($0.formatted(.number.precision(.fractionLength(1))))") } ?? missingValue)
        ]
        return cards.map { card in
            var card = card
            card.showsIcon = showingIcons
            return card
        }
    }
}


/// One headline fact: an icon and label above a large value.
private struct HighlightCard: View {
    let title: LocalizedStringKey
    let symbol: String
    let value: Text
    var showsIcon = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .labelStyle(HighlightLabelStyle(showsIcon: showsIcon))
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
    var showsIcon = true

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            if showsIcon {
                configuration.icon
                    .foregroundStyle(Color.accentColor)
            }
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
