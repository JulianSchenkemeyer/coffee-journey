//
//  FavoritesSection.swift
//  coffee-journey
//

import SwiftUI
import SwiftData


struct FavoritesSection: View {
    let favorites: BrewStatistics.Favorites

    var body: some View {
        StatsSection(title: "Favorites", subtitle: "What you brewed most.") {
            VStack(spacing: 12) {
                if let coffee = favorites.coffee {
                    StatsRow(title: "Coffee", value: Text(coffee.subject.name),
                             detail: Text("^[\(coffee.brewCount) brew](inflect: true)"))
                }
                if let roaster = favorites.roaster {
                    StatsRow(title: "Roaster", value: Text(roaster.subject),
                             detail: Text("^[\(roaster.brewCount) brew](inflect: true)"))
                }
                if let roast = favorites.roast {
                    StatsRow(title: "Roast", value: Text(roast.subject.rawValue.capitalized),
                             detail: Text("^[\(roast.brewCount) brew](inflect: true)"))
                }
                if let pair = favorites.equipmentPair {
                    StatsRow(title: "Equipment", value: Text(pair.subject.equipmentPairName),
                             detail: Text("^[\(pair.brewCount) brew](inflect: true)"))
                }

                if let best = favorites.bestCoffee {
                    StatsRow(title: "Best Rated", value: Text(best.coffee.name),
                             detail: Text("\(best.thumbsUpRate.formatted(.percent.precision(.fractionLength(0)))) thumbs up"))
                } else {
                    StatsRow(title: "Best Rated", value: Text("Not enough brews yet"),
                             detail: Text("Needs \(BrewStatistics.Favorites.minimumBrewsForBest) brews of one coffee"))
                }
            }
        }
    }
}


#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    @Previewable @Query var brews: [Brew]
    @Previewable @Query var refills: [Refill]

    ScrollView {
        FavoritesSection(favorites: BrewStatistics(brews: brews, refills: refills, period: .all).favorites)
            .padding(24)
    }
}

#endif
