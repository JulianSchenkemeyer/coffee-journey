//
//  ContentView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 24.10.25.
//

import SwiftUI

struct ContentView: View {
    // Each tab gets its own independent router instance, scoped via .environment below.
    // This ensures navigation state is isolated per tab.
    @State private var coffeeRouter = Router()
    @State private var equipmentRouter = Router()

    var body: some View {
        AlertCoordinatorView {
            SheetCoordinatorView {
                TabView {
                    Tab("Coffee", systemImage: CJSymbol.Navigation.coffee) {
                        CoffeeShelfView()
                            .environment(\.router, coffeeRouter)
                    }
                    Tab("Equipment", systemImage: CJSymbol.Navigation.equipment) {
                        EquipmentShelfView()
                            .environment(\.router, equipmentRouter)
                    }
                    // Display-only, so it needs no router of its own.
                    Tab("Stats", systemImage: CJSymbol.Navigation.stats) {
                        StatsView()
                    }
                }
            }
            .handlesAppLinks()
        }
    }
}

#Preview(traits: .sampleData) {
    ContentView()
}
