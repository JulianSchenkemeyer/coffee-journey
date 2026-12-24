//
//  RhythmSection.swift
//  coffee-journey
//

import SwiftUI
import SwiftData
import Charts


struct RhythmSection: View {
    let rhythm: BrewStatistics.Rhythm

    private var calendar: Calendar { .current }

    var body: some View {
        StatsSection(title: "Rhythm", subtitle: "When you brew.") {
            StatsBlock(title: "Brews by Weekday", caption: Text("Number of brews on each day of the week.")) {
                Chart(rhythm.byWeekday) { entry in
                    BarMark(
                        x: .value("Weekday", calendar.shortWeekdaySymbols[entry.weekday - 1]),
                        y: .value("Brews", entry.count),
                        width: .ratio(0.6)
                    )
                    .foregroundStyle(Color.accentColor)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                }
                // Seven bars leave room to print each count under its weekday, which makes a
                // y axis unnecessary.
                .chartXAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let weekday = value.as(String.self) {
                                VStack(spacing: 1) {
                                    Text(count(on: weekday), format: .number)
                                        .font(.caption.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(Color.primary)
                                    Text(weekday)
                                }
                            }
                        }
                    }
                }
                .chartYAxis(.hidden)
                .frame(height: 150)
            }

            if let peakHour = rhythm.peakHour {
                StatsBlock(title: "Brews by Time of Day",
                           caption: Text("Most brews around \(time(at: peakHour), format: .dateTime.hour().minute()).")) {
                    TimeOfDayChart(byHour: rhythm.byHour)
                }
            }

            if !rhythm.busiestDays.isEmpty {
                StatsBlock(title: "Busiest Days") {
                    VStack(spacing: 6) {
                        ForEach(rhythm.busiestDays) { day in
                            StatsRow(title: "\(day.day, format: dayFormat(for: day.day))",
                                     value: Text("^[\(day.count) brew](inflect: true)"))
                        }
                    }
                }
            }
        }
    }

    private func count(on weekdaySymbol: String) -> Int {
        rhythm.byWeekday.first { calendar.shortWeekdaySymbols[$0.weekday - 1] == weekdaySymbol }?.count ?? 0
    }

    /// Adds the year only for days outside the current one, which Year and All can reach.
    private func dayFormat(for day: Date) -> Date.FormatStyle {
        let format = Date.FormatStyle.dateTime.weekday(.wide).day().month()
        return calendar.isDate(day, equalTo: .now, toGranularity: .year) ? format : format.year()
    }

    private func time(at hour: Int) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: .now) ?? .now
    }
}


/// Brews per hour, limited to the hours around the first and last brew time so the
/// bars aren't lost in a day of empty hours.
private struct TimeOfDayChart: View {
    let byHour: [BrewStatistics.HourCount]

    private var calendar: Calendar { .current }

    private var shownHours: ClosedRange<Int> {
        let hours = byHour.filter { $0.count > 0 }.map(\.hour)
        guard let first = hours.min(), let last = hours.max() else { return 0...23 }
        return max(first - 1, 0)...min(last + 1, 23)
    }

    // Hours are plotted as times of today, so the axis can show them as clock times.
    private func time(at hour: Int) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: .now) ?? .now
    }

    var body: some View {
        let hours = shownHours
        let start = time(at: hours.lowerBound)
        let end = calendar.date(byAdding: .hour, value: 1, to: time(at: hours.upperBound)) ?? start
        let labelStride = hours.count > 12 ? 4 : hours.count > 6 ? 2 : 1

        Chart(byHour.filter { hours.contains($0.hour) }) { entry in
            BarMark(
                x: .value("Time", time(at: entry.hour), unit: .hour),
                y: .value("Brews", entry.count),
                width: .ratio(0.7)
            )
            .foregroundStyle(Color.accentColor)
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2))
        }
        .chartXScale(domain: start...end)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: labelStride)) { _ in
                AxisTick()
                AxisValueLabel(format: .dateTime.hour().minute())
            }
        }
        .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
        .chartYAxisLabel("Brews")
        .frame(height: 150)
    }
}


#Preview(traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var brews: [Brew]
    @Previewable @Query var refills: [Refill]

    ScrollView {
        RhythmSection(rhythm: BrewStatistics(brews: brews, refills: refills, period: .year).rhythm)
            .padding(24)
    }
}
