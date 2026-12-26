//
//  ConsumptionSection.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI
import SwiftData
import Charts


struct ConsumptionSection: View {
    let consumption: BrewStatistics.Consumption
    let period: StatsPeriod

    // Brewed carries the accent, bought is context in gray. Checked to stay apart for
    // color-blind readers in light and dark mode; the legend names both.
    private let brewedLabel = String(localized: "Brewed")
    private let boughtLabel = String(localized: "Bought")

    var body: some View {
        StatsSection(title: "Consumption", subtitle: "Beans that went into brews, compared with beans you bought.") {
            StatsBlock(title: bucketTitle) {
                Chart(consumption.buckets) { bucket in
                    BarMark(
                        x: .value("Date", bucket.start, unit: period.bucketUnit),
                        y: .value("Grams", bucket.gramsBrewed)
                    )
                    .foregroundStyle(by: .value("Beans", brewedLabel))
                    .position(by: .value("Beans", brewedLabel))
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2))

                    BarMark(
                        x: .value("Date", bucket.start, unit: period.bucketUnit),
                        y: .value("Grams", bucket.gramsBought)
                    )
                    .foregroundStyle(by: .value("Beans", boughtLabel))
                    .position(by: .value("Beans", boughtLabel))
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2))
                }
                .chartForegroundStyleScale([
                    brewedLabel: Color.accentColor,
                    boughtLabel: Color(.systemGray3)
                ])
                .chartLegend(position: .top, alignment: .leading)
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine()
                        if let grams = value.as(Double.self) {
                            // A bare zero, so the baseline doesn't read "0 g" under "1 kg".
                            AxisValueLabel(grams == 0 ? 0.formatted() : StatsFormat.mass(grams: grams))
                        }
                    }
                }
                .chartXAxis { xAxis }
                .frame(height: 160)
            }

            StatsRow(title: "Beans Bought", value: Text(StatsFormat.mass(grams: consumption.gramsBought)))

            if !consumption.coffees.isEmpty {
                CoffeeUsageList(coffees: consumption.coffees, gramsBrewed: consumption.gramsBrewed)
            }
        }
    }

    private var bucketTitle: LocalizedStringKey {
        switch period {
        case .week: "Beans per Day"
        case .month: "Beans per Week"
        case .year, .all: "Beans per Month"
        }
    }

    @AxisContentBuilder
    private var xAxis: some AxisContent {
        switch period {
        case .week:
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
            }
        case .month:
            AxisMarks(values: .stride(by: .weekOfYear)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated), centered: true)
            }
        case .year:
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisValueLabel(format: .dateTime.month(.narrow), centered: true)
            }
        case .all:
            // Can span years, so Charts picks how many months to label.
            AxisMarks(values: .automatic(desiredCount: 6)) { _ in
                AxisValueLabel()
            }
        }
    }
}


/// Breaks the beans brewed down by coffee, most first, with a button to show the rest
/// in place. The names are in the primary color and each has a share bar, so the list
/// doesn't read as more figures like "Beans Bought".
/// Its own view, so that expanding it doesn't rebuild the chart above.
private struct CoffeeUsageList: View {
    let coffees: [BrewStatistics.CoffeeUsage]
    let gramsBrewed: Double

    /// How many coffees the list shows before it's expanded.
    private static let collapsedCoffeeCount = 2
    @State private var showsAllCoffees = false

    var body: some View {
        let shown = showsAllCoffees ? coffees[...] : coffees.prefix(Self.collapsedCoffeeCount)

        return StatsBlock(title: "Beans per Coffee",
                          caption: Text("The ^[\(coffees.count) coffee](inflect: true) you brewed, by beans used.")) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(shown) { usage in
                    coffeeRow(usage)
                }

                if coffees.count > Self.collapsedCoffeeCount {
                    Button {
                        withAnimation { showsAllCoffees.toggle() }
                    } label: {
                        Text(showsAllCoffees ? "Show Less" : "Show All ^[\(coffees.count) Coffee](inflect: true)")
                            .font(.subheadline)
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private func coffeeRow(_ usage: BrewStatistics.CoffeeUsage) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(usage.coffee.name)
                    .lineLimit(1)
                Spacer(minLength: 12)
                Text(StatsFormat.mass(grams: usage.gramsBrewed))
                    .monospacedDigit()
                Text("^[\(usage.brewCount) brew](inflect: true)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)

            ShareBar(share: gramsBrewed > 0 ? usage.gramsBrewed / gramsBrewed : 0)
        }
        .accessibilityElement(children: .combine)
    }
}


#if DEBUG

#Preview(traits: .sampleData) {
    @Previewable @Query var brews: [Brew]
    @Previewable @Query var refills: [Refill]

    ScrollView {
        ConsumptionSection(consumption: BrewStatistics(brews: brews, refills: refills, period: .year).consumption, period: .year)
            .padding(24)
    }
}

#endif
