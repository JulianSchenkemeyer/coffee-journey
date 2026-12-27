//
//  CoffeeShelfEntryView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 17.11.25.
//

import CoffeeCore
import SwiftUI
#if DEBUG
import CoffeeSampleData
#endif


struct CoffeeShelfEntryView: View {
    
    var coffee: Coffee

    @ScaledMetric(relativeTo: .title3) private var bagHeight: CGFloat = 30
    @ScaledMetric(relativeTo: .body) private var emptyBagHeight: CGFloat = 22

    private let bagAspectRatio: CGFloat = 22 / 30
    // Beyond this the bag would dominate the row at accessibility sizes.
    private let maxBagScale: CGFloat = 1.5

    var body: some View {
        if coffee.amountLeft > 0 {
            let fraction = SupplyLevel(brews: coffee.brews, amountLeft: coffee.amountLeft,
                                       lastRefill: coffee.latestRefillDate)?.fraction ?? 1

            HStack(spacing: 12) {
                bag(.level(fraction), height: min(bagHeight, 30 * maxBagScale))
                details(isLow: fraction < CoffeeConstants.Amount.lowLevelFraction)
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0))))
            .animationAfterSheet(value: coffee.amountLeft)
        } else {
            HStack(spacing: 12) {
                bag(.empty, height: min(emptyBagHeight, 22 * maxBagScale))
                emptyDetails
            }
        }
    }

    private func bag(_ fill: CoffeeBagIndicator.Fill, height: CGFloat) -> some View {
        CoffeeBagIndicator(roast: coffee.roast, fill: fill)
            .frame(width: height * bagAspectRatio, height: height)
    }

    private var emptyDetails: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(coffee.name)
                .fontDesign(.serif)

            Text("\(coffee.roaster) · ^[\(coffee.totalBrews) brew](inflect: true)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func details(isLow: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(coffee.name)
                .font(.title3)
                .fontDesign(.serif)
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(coffee.roaster)

                    if let latestRefill = coffee.newestRefill {
                        freshnessLabel(for: latestRefill.roastDate)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    supply(isLow: isLow)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
    
    // Brews left take priority over grams; without a brew history there is no forecast yet.
    @ViewBuilder
    private func supply(isLow: Bool) -> some View {
        let forecast = SupplyForecast(brews: coffee.brews, amountLeft: coffee.amountLeft)
        let grams = Text(Measurement(value: coffee.amountLeft, unit: UnitMass.grams),
                         format: .measurement(width: .abbreviated, usage: .asProvided))
            .contentTransition(.numericText(value: coffee.amountLeft))

        if forecast == nil {
            grams.foregroundStyle(.primary)
        } else {
            grams
        }

        if let forecast {
            Text("~^[\(forecast.brewsLeft) brew](inflect: true)")
                .fontWeight(.semibold)
                .foregroundStyle(isLow ? Color.semanticWarning : .primary)
                .contentTransition(.numericText(value: Double(forecast.brewsLeft)))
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

#if DEBUG

#Preview {
    CoffeeShelfEntryView(coffee: Coffee.Mock.espresso)
    CoffeeShelfEntryView(coffee: Coffee.Mock.filter)
    CoffeeShelfEntryView(coffee: Coffee.Mock.darkRoast)
}

#endif
