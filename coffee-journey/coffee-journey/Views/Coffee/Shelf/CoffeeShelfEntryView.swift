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
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(coffee.roaster)
                    
                    if let latestRefill = coffee.newestRefill {
                        Text(
                            latestRefill.roastDate,
                            format: .dateTime
                                .hour(.omitted)
                                .minute(.omitted)
                        )
                        
                        if coffee.amountLeft > 0 {
                            Text(latestRefill.roastDate,
                                 format: Date.RelativeFormatStyle(
                                    allowedFields: [.day, .week], presentation: .numeric)
                            )
                            .foregroundStyle(roast​Freshness​Color(for: latestRefill.roastDate))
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

    private func roast​Freshness​Color(for date: Date) -> Color {
        let days = Calendar.current.dateComponents([.day], from: date, to: .now).day ?? 0
        switch days {
        case ..<CoffeeConstants.Freshness.peak.lowerBound: return .semanticWarning.opacity(0.5)
        case CoffeeConstants.Freshness.peak: return .semanticPositive
        case ..<CoffeeConstants.Freshness.fading.lowerBound: return .secondary
        case ..<45: return .semanticNegative.opacity(0.4) // getting older
        case ..<60: return .semanticNegative.opacity(0.5)
        case ..<68: return .semanticNegative.opacity(0.75)
        case ..<CoffeeConstants.Freshness.fading.upperBound: return .semanticNegative
        default: return .secondary
        }
    }
}

#Preview {
    CoffeeShelfEntryView(coffee: Coffee.Mock.espresso)
    CoffeeShelfEntryView(coffee: Coffee.Mock.filter)
    CoffeeShelfEntryView(coffee: Coffee.Mock.darkRoast)
}
