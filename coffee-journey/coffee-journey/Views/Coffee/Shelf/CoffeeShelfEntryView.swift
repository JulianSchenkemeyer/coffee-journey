//
//  CoffeeShelfEntryView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 17.11.25.
//

import SwiftUI


struct CoffeeShelfEntryView: View {
    
    var coffee: Coffee
    
    private var roast: RoastCategory {
        RoastCategory(rawValue: coffee.roastCategory) ?? .medium
    }

    var body: some View {
        HStack(spacing: 12) {
            Capsule()
                .fill(roast.color.gradient)
                .frame(width: 5)

            details
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(coffee.name)
                .font(.title3)
                .fontDesign(.serif)
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(coffee.roaster)
                    
                    // In-stock coffees show the bean age; used-up ones keep the roast date for reference.
                    if let latestRefill = coffee.newestRefill {
                        if coffee.amountLeft > 0 {
                            freshnessLabel(for: latestRefill.roastDate)
                        } else {
                            Text(
                                latestRefill.roastDate,
                                format: .dateTime
                                    .hour(.omitted)
                                    .minute(.omitted)
                            )
                        }
                    }

                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    supply

                    // In-stock coffees show the forecast instead; the total is only a summary for used-up ones.
                    if coffee.amountLeft == 0 {
                        Text("Brews: \(coffee.totalBrews)")
                    }
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
    
    // Brews left take priority over grams; without a brew history there is no forecast yet.
    @ViewBuilder
    private var supply: some View {
        let forecast = SupplyForecast(brews: coffee.brews, amountLeft: coffee.amountLeft)
        let level = SupplyLevel(brews: coffee.brews, amountLeft: coffee.amountLeft, lastRefill: coffee.lastRefill)
        let isLow = (level?.fraction ?? 1) < CoffeeConstants.Amount.lowLevelFraction
        let grams = Text(Measurement(value: coffee.amountLeft, unit: UnitMass.grams),
                         format: .measurement(width: .abbreviated, usage: .asProvided))

        if forecast == nil {
            grams.foregroundStyle(.primary)
        } else {
            grams
        }

        if let level {
            ProgressView(value: level.fraction)
                .tint(isLow ? .semanticWarning : roast.color)
                .frame(width: 80)
        }

        if let forecast {
            Text("~^[\(forecast.brewsLeft) brew](inflect: true)")
                .fontWeight(.semibold)
                .foregroundStyle(isLow ? Color.semanticWarning : .primary)
        }
    }

    private func freshnessLabel(for roastDate: Date) -> some View {
        let freshness = BeanFreshness(roastDate: roastDate)

        return HStack(spacing: 4) {
            if let symbol = symbol(for: freshness.phase) {
                Image(systemName: symbol)
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
            Text(roastDate, format: Date.RelativeFormatStyle(allowedFields: [.day, .week], presentation: .numeric))
        }
        .foregroundStyle(color(for: freshness))
    }

    private func symbol(for phase: BeanFreshness.Phase) -> String? {
        switch phase {
        case .resting: CJSymbol.Freshness.resting
        case .peak: CJSymbol.Freshness.peak
        case .good: nil
        case .fading: CJSymbol.Freshness.fading
        case .stale: CJSymbol.Freshness.stale
        }
    }

    private func color(for freshness: BeanFreshness) -> Color {
        switch freshness.phase {
        case .resting: .semanticWarning
        case .peak: .semanticPositive
        case .good: .secondary
        case .fading:
            // Deepens towards stale.
            switch freshness.days {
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
    CoffeeShelfEntryView(coffee: Coffee.Mock.espresso)
    CoffeeShelfEntryView(coffee: Coffee.Mock.filter)
    CoffeeShelfEntryView(coffee: Coffee.Mock.darkRoast)
}
