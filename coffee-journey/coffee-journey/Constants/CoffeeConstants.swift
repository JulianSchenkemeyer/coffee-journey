//
//  CoffeeConstants.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.02.26.
//

enum CoffeeConstants {
    enum Amount {
        static let range: ClosedRange<Double> = 0.0...2000.0
        static let step: Double = 5.0
        /// A refill of 0 g would only change the date.
        static let refillRange: ClosedRange<Double> = step...range.upperBound
        static let defaultValue: Double = 250.0
        static let lowThreshold: Double = 50.0
        /// Share of the amount at the last refill below which a coffee counts as running low.
        static let lowLevelFraction: Double = 0.2
    }

    enum Rating {
        static let range: ClosedRange<Double> = 0.0...5.0
        static let step: Double = 0.5
        static let defaultValue: Double = 3.0
    }

    /// Days off roast. Before `peak` the beans are still resting; from the end of `fading` they are stale.
    enum Freshness {
        static let peak: Range<Int> = 8..<22
        static let fading: Range<Int> = 35..<75
    }
}
