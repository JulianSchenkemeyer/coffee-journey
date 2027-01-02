//
//  Calendar+Extension.swift
//  coffee-journey
//

import Foundation


public extension Calendar {
    /// The start of each of the next days. Widgets use it to plan for values that change with the day.
    nonisolated func midnights(after date: Date, count: Int) -> [Date] {
        let today = startOfDay(for: date)
        // Not a multiple of 24 hours, because a day can be shorter or longer when the clocks change.
        // `startOfDay` is for places where a day starts at 1:00 then. The days after it would start late too.
        return (1...count).compactMap { self.date(byAdding: .day, value: $0, to: today) }.map(startOfDay)
    }
}

extension Calendar {
    /// Counts calendar days, so the time of day doesn't matter. Negative if `end` is on an earlier day.
    nonisolated func days(from start: Date, to end: Date) -> Int {
        dateComponents([.day], from: startOfDay(for: start), to: startOfDay(for: end)).day ?? 0
    }
}
