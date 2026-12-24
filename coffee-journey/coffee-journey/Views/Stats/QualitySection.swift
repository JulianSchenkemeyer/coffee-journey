//
//  QualitySection.swift
//  coffee-journey
//

import SwiftUI
import SwiftData
import Charts


struct QualitySection: View {
    let quality: BrewStatistics.Quality
    let period: StatsPeriod

    var body: some View {
        StatsSection(title: "Quality", subtitle: "How your brews turned out.") {
            if quality.rateBuckets.count > 1 {
                StatsBlock(title: rateTitle, caption: Text("Share of brews you rated thumbs up.")) {
                    Chart(quality.rateBuckets) { bucket in
                        LineMark(
                            x: .value("Date", bucket.start, unit: period.bucketUnit),
                            y: .value("Thumbs Up", bucket.thumbsUpRate)
                        )
                        .lineStyle(StrokeStyle(lineWidth: 2))
                        .foregroundStyle(Color.accentColor)

                        PointMark(
                            x: .value("Date", bucket.start, unit: period.bucketUnit),
                            y: .value("Thumbs Up", bucket.thumbsUpRate)
                        )
                        .symbolSize(64)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityValue(Text("\(bucket.thumbsUpRate.formatted(.percent.precision(.fractionLength(0)))), ^[\(bucket.brewCount) brew](inflect: true)"))
                    }
                    .chartYScale(domain: 0...1)
                    .chartXAxis { AxisMarks { AxisValueLabel() } }
                    .chartYAxis {
                        AxisMarks(values: [0, 0.5, 1]) { value in
                            AxisGridLine()
                            if let rate = value.as(Double.self) {
                                AxisValueLabel(rate.formatted(.percent.precision(.fractionLength(0))))
                            }
                        }
                    }
                    .frame(height: 140)
                }
            }

            StatsBlock(title: "Taste", caption: Text("How your brews tasted, from sour to bitter.")) {
                TasteBalanceList(balance: quality.tasteBalance)
            }

            if let time = quality.averageExtractionTime {
                StatsRow(title: "Avg. Brew Time", value: Text("\(time.formatted(.number.precision(.fractionLength(0)))) \(RecipeConstants.ExtractionTime.unit)"))
            }
        }
    }

    private var rateTitle: LocalizedStringKey {
        switch period {
        case .week: "Thumbs Up per Day"
        case .month: "Thumbs Up per Week"
        case .year, .all: "Thumbs Up per Month"
        }
    }
}


/// One row per side of balanced: its name, a bar against all brews, and its share.
private struct TasteBalanceList: View {
    let balance: BrewStatistics.TasteBalance

    var body: some View {
        VStack(spacing: 10) {
            row("Sour or Bright", count: balance.sourSide)
            row("Balanced", count: balance.balanced)
            row("Dry or Bitter", count: balance.bitterSide)
        }
    }

    private func share(of count: Int) -> Double {
        balance.total > 0 ? Double(count) / Double(balance.total) : 0
    }

    private func row(_ title: LocalizedStringKey, count: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(share(of: count), format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)

            ShareBar(share: share(of: count))
        }
        .accessibilityElement(children: .combine)
    }
}


#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var brews: [Brew]
    @Previewable @Query var refills: [Refill]

    ScrollView {
        QualitySection(quality: BrewStatistics(brews: brews, refills: refills, period: .year).quality, period: .year)
            .padding(24)
    }
}

#endif
