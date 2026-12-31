//
//  EquipmentUsageSection.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI
import SwiftData
import Charts


/// How often the equipment was used, and the key figures of the brews made with it.
struct EquipmentUsageSection: View {
    let brews: EquipmentStatistics.BrewFigures
    let monthlyUses: [EquipmentStatistics.MonthlyUses]
    let maintenanceDates: [Date]

    var body: some View {
        StatsSection(title: "Usage", subtitle: "From the brews still in your history.") {
            StatsBlock(title: "Brews per Month") {
                if monthlyUses.contains(where: { $0.count > 0 }) {
                    UsesPerMonthChart(monthlyUses: monthlyUses, maintenanceDates: maintenanceDates)
                } else {
                    Text("No brews in the last 12 months.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 12) {
                StatsRow(title: "Thumbs Up", value: Text(brews.thumbsUpRate, format: .percent.precision(.fractionLength(0))))
                StatsRow(title: "Beans Used", value: Text(StatsFormat.mass(grams: brews.gramsBrewed)))
                StatsRow(title: "Coffees", value: Text(brews.coffeeCount, format: .number))
                StatsRow(title: "First Brew", value: Text(brews.firstUse, format: .dateTime.day().month().year()))
                StatsRow(title: "Last Brew", value: Text(brews.lastUse, format: .dateTime.day().month().year()))
            }
        }
    }
}


private struct UsesPerMonthChart: View {
    let monthlyUses: [EquipmentStatistics.MonthlyUses]
    let maintenanceDates: [Date]

    @ScaledMetric(relativeTo: .caption) private var markerHeight = 11

    var body: some View {
        // Older ones would stretch the axis.
        let shownMaintenances = maintenanceDates.filter { $0 >= monthlyUses.first?.start ?? .distantPast }

        VStack(alignment: .leading, spacing: 8) {
            if !shownMaintenances.isEmpty {
                HStack(spacing: 4) {
                    Path { path in
                        path.move(to: CGPoint(x: 0.5, y: 0))
                        path.addLine(to: CGPoint(x: 0.5, y: markerHeight))
                    }
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                    .frame(width: 1, height: markerHeight)
                    Text("Maintenance")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Chart {
                ForEach(monthlyUses) { month in
                    BarMark(x: .value("Month", month.start, unit: .month), y: .value("Brews", month.count))
                        .foregroundStyle(Color.accentColor)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2))
                }

                ForEach(shownMaintenances, id: \.self) { date in
                    RuleMark(x: .value("Maintenance", date))
                        // `.primary` would be a shade of the accent color here and vanish in front of the bars.
                        .foregroundStyle(Color.primary)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { _ in
                    AxisValueLabel(format: .dateTime.month(.narrow), centered: true)
                }
            }
            .frame(height: 160)
            // The bars and lines read as unrelated values, so VoiceOver gets one line per month
            // and one per maintenance instead.
            .accessibilityRepresentation {
                VStack {
                    ForEach(monthlyUses) { month in
                        Text("\(month.start, format: .dateTime.month(.wide).year()): ^[\(month.count) brew](inflect: true)")
                    }
                    ForEach(shownMaintenances, id: \.self) { date in
                        Text("Maintenance on \(date, format: .dateTime.day().month(.wide).year())")
                    }
                }
            }
        }
    }
}


#Preview(traits: .sampleData) {
    @Previewable @Query(filter: Equipment.isBrewer, sort: \Equipment.name) var machines: [Equipment]

    ScrollView {
        VStack(spacing: 24) {
            ForEach(machines) { machine in
                let statistics = EquipmentStatistics(equipment: machine)
                if let brews = statistics.brews {
                    EquipmentUsageSection(brews: brews, monthlyUses: statistics.monthlyUses,
                                          maintenanceDates: statistics.maintenance.entries.map(\.date))
                }
            }
        }
        .padding(24)
    }
}
