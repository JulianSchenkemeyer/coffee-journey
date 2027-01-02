//
//  StatsFormatTests.swift
//  coffee-journey
//

import Foundation
import Testing
@testable import coffee_journey


// Expected numbers are formatted too, so the tests don't depend on the region of the device.
struct StatsFormatTests {

    @Test func massStaysInGramsBelowOneKilogram() {
        let text = StatsFormat.mass(grams: 999)

        #expect(text.contains(999.formatted()))
        #expect(!text.contains("kg"))
    }

    @Test func massSwitchesToKilogramsAtOneKilogram() {
        #expect(StatsFormat.mass(grams: 1_000).contains("kg"))
        #expect(StatsFormat.mass(grams: 1_540).contains(1.5.formatted()))
        #expect(StatsFormat.mass(grams: -1_500).contains("kg"))
    }

    @Test func massShowsDecimalsOnlyWhenAsked() {
        #expect(!StatsFormat.mass(grams: 18.4).contains(18.4.formatted()))
        #expect(StatsFormat.mass(grams: 18.4, gramDigits: 0...1).contains(18.4.formatted()))
    }

    @Test(arguments: [999.0, 1_540.0])
    func `a spelled out mass doesn't use the symbol`(_ grams: Double) {
        let symbol = grams < 1_000 ? "g" : "kg"
        let words = { (text: String) in text.split { $0.isWhitespace }.map(String.init) }

        #expect(words(StatsFormat.mass(grams: grams)).contains(symbol))
        #expect(!words(StatsFormat.mass(grams: grams, width: .wide)).contains(symbol))
    }

    @Test func countIsShortenedFromTenThousand() {
        #expect(StatsFormat.count(9_999) == 9_999.formatted())
        #expect(StatsFormat.count(12_000) == 12_000.formatted(.number.notation(.compactName)))
        #expect(StatsFormat.count(12_000) != 12_000.formatted())
    }
}
