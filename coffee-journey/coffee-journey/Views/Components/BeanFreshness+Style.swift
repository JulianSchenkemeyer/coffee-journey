//
//  BeanFreshness+Style.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI


extension BeanFreshness {
    /// `nil` while the beans are neither at their best nor getting old.
    var symbol: String? {
        switch phase {
        case .resting: CJSymbol.Freshness.resting
        case .peak: CJSymbol.Freshness.peak
        case .good: nil
        case .fading: CJSymbol.Freshness.fading
        case .stale: CJSymbol.Freshness.stale
        }
    }

    var color: Color {
        switch phase {
        case .resting: .semanticWarning
        case .peak: .semanticPositive
        case .good: .secondary
        case .fading:
            // Deepens towards stale.
            switch days {
            case ..<45: .semanticNegative.opacity(0.4)
            case ..<60: .semanticNegative.opacity(0.5)
            case ..<68: .semanticNegative.opacity(0.75)
            default: .semanticNegative
            }
        case .stale: .semanticNegative
        }
    }
}


#Preview {
    VStack(alignment: .leading, spacing: 8) {
        // One for each phase, and for each step of fading.
        ForEach([3, 14, 28, 40, 50, 65, 70, 90], id: \.self) { days in
            let freshness = BeanFreshness(roastDate: .now.addingTimeInterval(-Double(days) * 24 * 60 * 60))
            Label("\(days) days", systemImage: freshness.symbol ?? "minus")
                .foregroundStyle(freshness.color)
        }
    }
}
