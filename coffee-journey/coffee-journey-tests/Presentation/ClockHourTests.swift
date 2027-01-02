//
//  ClockHourTests.swift
//  coffee-journey
//

import Foundation
import Testing
@testable import coffee_journey


struct ClockHourTests {
    @Test(arguments: [0, 9, 15, 23])
    func `an hour reads the same in the time zone of the device`(_ hour: Int) throws {
        // A day without a clock change, in the time zone of the device.
        let local = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: hour)))

        #expect(ClockHour.text(hour) == local.formatted(.dateTime.hour().minute()))
    }
}
