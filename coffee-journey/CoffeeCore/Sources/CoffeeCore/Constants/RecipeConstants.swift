//
//  RecipeConstants.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.02.26.
//

public enum RecipeConstants {
    public enum Beans {
        public static let range: ClosedRange<Double> = 0.0...50.0
        public static let step: Double = 0.1
        public static let defaultValue: Double = 18.0
        public static let unit = "g"
    }

    public enum GrindSetting {
        public static let range: ClosedRange<Double> = 0.0...50.0
        // nonisolated: read from the (nonisolated) Equipment model extension.
        public nonisolated static let steppedStep: Double = 1.0
        public nonisolated static let steplessStep: Double = 0.1
        public nonisolated static let defaultValue: Double = 12.0
    }

    public enum Temperature {
        public static let range: ClosedRange<Int> = 80...100
        public static let step: Int = 1
        public static let defaultValue: Int = 96
        public static let unit = "°C"
    }

    public enum ExtractionTime {
        public static let range: ClosedRange<Int> = 0...180
        public static let step: Int = 1
        public static let defaultValue: Int = 30
        public static let unit = "s"
    }

    public enum Output {
        public static let range: ClosedRange<Double> = 0.0...100.0
        public static let step: Double = 0.1
        public static let defaultValue: Double = 36.0
        public static let unit = "g"
    }

    public enum Taste {
        public static let range: ClosedRange<Double> = 1.0...5.0
        public static let step: Double = 1
        public static let defaultValue: Double = 3
    }

    public enum Clarity {
        public static let range: ClosedRange<Double> = 1.0...5.0
        public static let step: Double = 1
        public static let defaultValue: Double = 3
    }
    
    public enum Ratio {
        public static let unit = ""
    }
    
    public enum FlowRate {
        public static let unit = "g/s"
    }
}
