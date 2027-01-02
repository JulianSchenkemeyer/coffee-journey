//
//  CalendarExtensionTests.swift
//  coffee-journey
//

import Foundation
import Testing
@testable import CoffeeCore


struct CalendarExtensionTests {

    private let calendar: Calendar

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        self.calendar = calendar
    }

    private func date(month: Int, day: Int, hour: Int = 0) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour)))
    }

    @Test func `the midnights start with the next day`() throws {
        let midnights = calendar.midnights(after: try date(month: 5, day: 30, hour: 15), count: 3)

        #expect(midnights == [try date(month: 5, day: 31), try date(month: 6, day: 1), try date(month: 6, day: 2)])
    }

    @Test func `at midnight, the next one is a day later`() throws {
        #expect(calendar.midnights(after: try date(month: 5, day: 4), count: 1) == [try date(month: 5, day: 5)])
    }

    // The clocks change on March 29 and October 25.
    @Test(arguments: [(3, 28), (10, 24)])
    func `the midnights stay at midnight when the clocks change`(month: Int, day: Int) throws {
        let midnights = calendar.midnights(after: try date(month: month, day: day, hour: 15), count: 2)

        #expect(midnights == [try date(month: month, day: day + 1), try date(month: month, day: day + 2)])
    }

    // In Egypt, April 24 starts at 1:00.
    @Test func `the day after one without a midnight starts at midnight`() throws {
        var calendar = calendar
        calendar.timeZone = try #require(TimeZone(identifier: "Africa/Cairo"))
        let dayWithoutMidnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 4, day: 24, hour: 15)))
        let nextMidnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 4, day: 25)))

        #expect(calendar.midnights(after: dayWithoutMidnight, count: 1) == [nextMidnight])
    }
}
