//
//  StatsView.swift
//  coffee-journey
//

import SwiftUI
import SwiftData


/// Overall numbers across every coffee on the shelf. Read-only: nothing here changes data.
struct StatsView: View {
    @Query private var brews: [Brew]
    @Query private var refills: [Refill]

    @State private var period: StatsPeriod
    /// The width the sections can use, measured inside the horizontal padding.
    @State private var contentWidth: CGFloat = 0

    init(period: StatsPeriod = .month) {
        _period = State(initialValue: period)
    }

    var body: some View {
        // Computed once per update and handed to each section.
        let stats = BrewStatistics(brews: brews, refills: refills, period: period)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Picker("Period", selection: $period) {
                        ForEach(StatsPeriod.allCases, id: \.self) { period in
                            Text(period.label).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)
                    // Four segments don't need the full width of a wide display.
                    .frame(maxWidth: 480, alignment: .leading)

                    if stats.brewCount == 0 {
                        ContentUnavailableView("No Brews",
                                               systemImage: CJSymbol.Navigation.stats,
                                               description: Text("Brews you log in this period show up here."))
                    } else {
                        let layout = StatsLayout(width: contentWidth)

                        HighlightsSection(stats: stats, columns: layout.highlightColumns,
                                          showsIcons: layout.highlightIcons, groupSpacing: 24)

                        if layout.sectionsSideBySide {
                            // Two columns, each with one tall and one short section, so their
                            // heights end up roughly even. They step aside for the fold.
                            FoldAwareColumns {
                                VStack(spacing: 24) {
                                    RhythmSection(rhythm: stats.rhythm)
                                    FavoritesSection(favorites: stats.favorites)
                                }
                            } trailing: {
                                VStack(spacing: 24) {
                                    ConsumptionSection(consumption: stats.consumption, period: period)
                                    QualitySection(quality: stats.quality, period: period)
                                }
                            }
                        } else {
                            RhythmSection(rhythm: stats.rhythm)
                            ConsumptionSection(consumption: stats.consumption, period: period)
                            QualitySection(quality: stats.quality, period: period)
                            FavoritesSection(favorites: stats.favorites)
                        }

                        Text("Stats cover the coffees on your shelf. Deleting a coffee also removes its brews from them.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { width in
                    contentWidth = width
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .cornerLightBackground()
            .navigationTitle("Stats")
        }
    }
}


/// How the stats screen arranges itself for the width it has, such as a phone in portrait
/// or the open iPhone Duo.
private struct StatsLayout {
    let width: CGFloat

    /// 2 cards per row on a phone, all 6 in one row when they fit, 3 in between,
    /// so no row is left half empty. The open iPhone Duo in landscape fits 6.
    var highlightColumns: Int {
        if width >= 720 { 6 } else if width >= 520 { 3 } else { 2 }
    }

    /// A row of 6 has room for the icons only from this width on.
    var highlightIcons: Bool { highlightColumns < 6 || width >= 900 }

    /// Side by side, each section gets about as much room as on a phone; any narrower and
    /// the charts get cramped. The open iPhone Duo is just above this width.
    var sectionsSideBySide: Bool { width >= 560 }
}


private extension StatsPeriod {
    var label: LocalizedStringKey {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .year: "Year"
        case .all: "All"
        }
    }
}


#Preview(traits: .modifier(SampleDataModifier())) {
    // The sample brews lie further back than a month.
    StatsView(period: .all)
}

#Preview("Wide", traits: .modifier(SampleDataModifier())) {
    StatsView(period: .all)
        .frame(width: 1000, height: 1400)
}

#Preview("Empty", traits: .modifier(SampleDataModifier())) {
    StatsView()
}
