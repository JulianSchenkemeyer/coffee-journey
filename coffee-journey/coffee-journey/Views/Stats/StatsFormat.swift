//
//  StatsFormat.swift
//  coffee-journey
//

import Foundation


/// Keeps large figures short enough to grasp at a glance.
enum StatsFormat {
    /// Totals from this many grams up are shown in kilograms.
    static let kilogramThreshold = 1_000.0
    /// Counts from this value up are shortened, such as 12K.
    static let compactCountThreshold = 10_000

    /// Grams below `kilogramThreshold`, kilograms with at most one decimal from there.
    /// `gramDigits` sets the decimals for amounts still shown in grams, such as a dose.
    static func mass(grams: Double, gramDigits: ClosedRange<Int> = 0...0,
                     width: Measurement<UnitMass>.FormatStyle.UnitWidth = .abbreviated) -> String {
        if abs(grams) >= kilogramThreshold {
            return Measurement(value: grams / 1_000, unit: UnitMass.kilograms)
                .formatted(.measurement(width: width, usage: .asProvided,
                                        numberFormatStyle: .number.precision(.fractionLength(0...1))))
        }
        return Measurement(value: grams, unit: UnitMass.grams)
            .formatted(.measurement(width: width, usage: .asProvided,
                                    numberFormatStyle: .number.precision(.fractionLength(gramDigits))))
    }

    static func count(_ value: Int) -> String {
        guard value >= compactCountThreshold else { return value.formatted(.number) }
        return value.formatted(.number.notation(.compactName).precision(.fractionLength(0...1)))
    }
}
