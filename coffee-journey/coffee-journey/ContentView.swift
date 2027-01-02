//
//  ContentView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//

import SwiftUI

struct ContentView: View {
    @State private var tabCoordinator = TabCoordinator()

    var body: some View {
        @Bindable var tabCoordinator = tabCoordinator

        AlertCoordinatorView {
            SheetCoordinatorView {
                TabView(selection: $tabCoordinator.selectedTab) {
                    Tab("Coffee", systemImage: CJSymbol.Navigation.coffee, value: .coffee) {
                        CoffeeShelfView()
                            .environment(\.router, tabCoordinator.coffeeRouter)
                    }
                    Tab("Equipment", systemImage: CJSymbol.Navigation.equipment, value: .equipment) {
                        EquipmentShelfView()
                            .environment(\.router, tabCoordinator.equipmentRouter)
                    }
                    Tab("Stats", systemImage: CJSymbol.Navigation.stats, value: .stats) {
                        StatsView()
                    }
                }
            }
            .handlesAppLinks(tabCoordinator: tabCoordinator)
        }
    }
}

#Preview(traits: .sampleData) {
    ContentView()
}
