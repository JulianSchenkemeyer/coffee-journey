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
                           caption: Text("Most brews around \(ClockHour.date(peakHour), format: ClockHour.format).")) {
                    TimeOfDayChart(byHour: rhythm.byHour)
                }
                // Text and Charts format dates in the environment's time zone.
                .environment(\.timeZone, ClockHour.calendar.timeZone)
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
}


/// Hours of the day as times on a fixed day in UTC, where no clock change can merge or skip
/// an hour. Views that show them set this calendar's time zone in the environment, so
/// 09:00 stays 09:00.
private enum ClockHour {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    static let format = Date.FormatStyle.dateTime.hour().minute()

    static func date(_ hour: Int) -> Date {
        Date(timeIntervalSinceReferenceDate: Double(hour) * 60 * 60)
    }
}


/// Brews per hour, limited to the hours around the first and last brew time so the
/// bars aren't lost in a day of empty hours.
private struct TimeOfDayChart: View {
    let byHour: [BrewStatistics.HourCount]

    private var shownHours: ClosedRange<Int> {
        let hours = byHour.filter { $0.count > 0 }.map(\.hour)
        guard let first = hours.min(), let last = hours.max() else { return 0...23 }
        return max(first - 1, 0)...min(last + 1, 23)
    }

    var body: some View {
        let hours = shownHours
        // Plotted as clock times, so the axis can label them that way.
        let start = ClockHour.date(hours.lowerBound)
        let end = ClockHour.date(hours.upperBound + 1)
        let labelStride = hours.count > 12 ? 4 : hours.count > 6 ? 2 : 1

        Chart(byHour.filter { hours.contains($0.hour) }) { entry in
            BarMark(
                x: .value("Time", ClockHour.date(entry.hour), unit: .hour, calendar: ClockHour.calendar),
                y: .value("Brews", entry.count),
                width: .ratio(0.7)
            )
            .foregroundStyle(Color.accentColor)
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2))
        }
        .chartXScale(domain: start...end)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: labelStride, calendar: ClockHour.calendar)) { value in
                AxisTick()
                // A Text label, because only Text formats in the environment's time zone.
                if let time = value.as(Date.self) {
                    AxisValueLabel { Text(time, format: ClockHour.format) }
                }
            }
        }
        .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
        .chartYAxisLabel("Brews")
        .frame(height: 150)
    }
}


#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var brews: [Brew]
    @Previewable @Query var refills: [Refill]

    ScrollView {
        RhythmSection(rhythm: BrewStatistics(brews: brews, refills: refills, period: .year).rhythm)
            .padding(24)
    }
}

#endif
