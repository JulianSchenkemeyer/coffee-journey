//
//  ClockHour.swift
//  coffee-journey
//

import Foundation


/// Hours of the day as times on a fixed day in UTC, where no clock change can merge or skip
/// an hour. Views that show them set this calendar's time zone in the environment, so
/// 09:00 stays 09:00.
enum ClockHour {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    static let format = Date.FormatStyle.dateTime.hour().minute()

    static func date(_ hour: Int) -> Date {
        Date(timeIntervalSinceReferenceDate: Double(hour) * 60 * 60)
    }

    /// For text outside of a view that sets the time zone.
    static func text(_ hour: Int) -> String {
        var format = format
        format.timeZone = calendar.timeZone
        return date(hour).formatted(format)
    }
}
