//
//  BeanFreshnessTests.swift
//  coffee-journey
//

import Foundation
import Testing
@testable import coffee_journey


@MainActor
struct BeanFreshnessTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func freshness(daysOffRoast days: Int) -> BeanFreshness {
        let roastDate = Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now
        return BeanFreshness(roastDate: roastDate, now: now)
    }

    @Test(arguments: [
        (0, BeanFreshness.Phase.resting), (7, .resting),
        (8, .peak), (21, .peak),
        (22, .good), (34, .good),
        (35, .fading), (74, .fading),
        (75, .stale), (200, .stale)
    ])
    func phaseFollowsDaysOffRoast(days: Int, expected: BeanFreshness.Phase) {
        let freshness = freshness(daysOffRoast: days)

        #expect(freshness.days == days)
        #expect(freshness.phase == expected)
    }

    @Test func countsCalendarDaysWhenBrewedEarlierInTheDayThanRoasted() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let roastDate = try #require(calendar.date(from: DateComponents(year: 2026, month: 4, day: 20, hour: 9, minute: 17)))
        let brewDate = try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 5, hour: 9, minute: 4)))

        #expect(BeanFreshness(roastDate: roastDate, now: brewDate, calendar: calendar).days == 15)
    }

    @Test func countsCalendarDaysAcrossDaylightSavingChange() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let roastDate = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 23, minute: 30)))
        let brewDate = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 30, hour: 0, minute: 10)))

        #expect(BeanFreshness(roastDate: roastDate, now: brewDate, calendar: calendar).days == 2)
    }
}
