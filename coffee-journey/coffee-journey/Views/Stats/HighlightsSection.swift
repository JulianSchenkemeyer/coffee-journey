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
    /// From `verticalFoldSpan`, read in a view that starts at the same x as this one.
    var fold: ClosedRange<CGFloat>?
    var groupSpacing: CGFloat = 24

    private static let spacing: CGFloat = 12

    var body: some View {
        let highlights = Highlight.allCases
        let showsIcon = showsIcons && fold == nil

        if fold != nil || columns == highlights.count {
            let half = highlights.count / 2
            FoldAwareColumns(fold: fold, spacing: groupSpacing) {
                grid(highlights[..<half], columns: half, showsIcon: showsIcon)
            } trailing: {
                grid(highlights[half...], columns: highlights.count - half, showsIcon: showsIcon)
            }
        } else {
            grid(highlights[...], columns: columns, showsIcon: showsIcon)
        }
    }

    private func grid(_ highlights: ArraySlice<Highlight>, columns: Int, showsIcon: Bool) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Self.spacing, alignment: .top), count: columns),
                  spacing: Self.spacing) {
            ForEach(highlights) { highlight in
                HighlightCard(title: highlight.title, symbol: highlight.symbol,
                              value: highlight.value(in: stats), showsIcon: showsIcon)
            }
        }
    }
}


/// The facts in the order they appear.
private enum Highlight: CaseIterable, Identifiable {
    case brews, brewsPerDay, beansUsed, averageDose, thumbsUp, averageRatio

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .brews: "Brews"
        case .brewsPerDay: "Brews per Day"
        case .beansUsed: "Beans Used"
        case .averageDose: "Avg. Dose"
        case .thumbsUp: "Thumbs Up"
        case .averageRatio: "Avg. Ratio"
        }
    }

    var symbol: String {
        switch self {
        case .brews: CJSymbol.Stats.brews
        case .brewsPerDay: CJSymbol.Stats.brewsPerDay
        case .beansUsed: CJSymbol.Stats.beansUsed
        case .averageDose: CJSymbol.Stats.averageDose
        case .thumbsUp: CJSymbol.Stats.thumbsUp
        case .averageRatio: CJSymbol.Stats.ratio
        }
    }

    func value(in stats: BrewStatistics) -> Text {
        let missing = Text(verbatim: "–")
        switch self {
        case .brews:
            return Text(StatsFormat.count(stats.brewCount))
        case .brewsPerDay:
            return Text(stats.rhythm.brewsPerDay, format: .number.precision(.fractionLength(0...1)))
        case .beansUsed:
            return Text(StatsFormat.mass(grams: stats.consumption.gramsBrewed))
        case .averageDose:
            return stats.consumption.averageDose.map { Text(StatsFormat.mass(grams: $0, gramDigits: 0...1)) } ?? missing
        case .thumbsUp:
            return stats.quality.thumbsUpRate.map { Text($0, format: .percent.precision(.fractionLength(0))) } ?? missing
        case .averageRatio:
            return stats.quality.averageRatio.map { Text("1:\($0.formatted(.number.precision(.fractionLength(1))))") } ?? missing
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


#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var brews: [Brew]
    @Previewable @Query var refills: [Refill]

    ScrollView {
        HighlightsSection(stats: BrewStatistics(brews: brews, refills: refills, period: .all))
            .padding(24)
    }
}

#endif
