//
//  CoffeeShelfView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 01.11.25.
//

import CoffeeCore
import Foundation
import SwiftUI
import SwiftData


struct CoffeeShelfView: View {
    private static let inStock = FetchDescriptor<Coffee>(
        predicate: #Predicate { $0.amountLeft > 0 },
        sortBy: [SortDescriptor(\.lastRefill), SortDescriptor(\.amountLeft, order: .reverse)]
    )

    /// A constant, because a computed property would create a new query each time the view is created.
    private static let recentlyEmptied: FetchDescriptor<Coffee> = {
        let oneYearAgo = Calendar.current.date(byAdding: .year, value: -1, to: Date())!
        return FetchDescriptor(
            predicate: #Predicate { $0.amountLeft == 0 && $0.lastRefill >= oneYearAgo },
            sortBy: [SortDescriptor(\.lastRefill, order: .reverse)]
        )
    }()

    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.router) private var router
    @Environment(\.sheetNamespace) private var sheetNamespace
    /// Previews only — the environment value is nil outside SheetCoordinatorView.
    @Namespace private var fallbackSheetNamespace

    @State private var searchTerm = ""
    
    @Query(inStock) private var inStockCoffees: [Coffee]
    @Query(recentlyEmptied) private var emptyCoffees: [Coffee]

    private var isShelfEmpty: Bool { inStockCoffees.isEmpty && emptyCoffees.isEmpty }

    var isLowOnCoffee: Bool {
        !isShelfEmpty && inStockCoffees.reduce(0) { $0 + $1.amountLeft } < CoffeeConstants.Amount.lowThreshold
    }

    var body: some View {
        @Bindable var router = router

        NavigationSplitView {
            Group {
                if searchTerm.isEmpty && isShelfEmpty {
                    emptyShelf
                } else if searchTerm.isEmpty {
                    shelf(selection: $router.selection)
                } else {
                    // Queries the store through `Coffee.search(for:)` rather than filtering the
                    // shelf's own results, so matches outside the stock/recent split still show up.
                    SearchResultsView(searchTerm: searchTerm,
                                      renderer: CoffeeRowRenderer(),
                                      selection: $router.selection)
                }
            }
            .cornerLightBackground()
            .navigationTitle("Coffee Shelf")
            .searchable(text: $searchTerm, placement: .navigationBarDrawer, prompt: "Search Coffees")
            .safeAreaInset(edge: .bottom) {
                if isLowOnCoffee {
                    LowCoffeeWarning()
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(.clear)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add Coffee", systemImage: CJSymbol.Action.add) {
                        sheetCoordinator.present(.addCoffee, from: .addCoffee)
                    }
                }
                .sheetZoomSource(.addCoffee, in: sheetNamespace ?? fallbackSheetNamespace)
            }
        } detail: {
            RouterView()
        }
        .cornerLightTint(for: router.selection)
    }

    private var emptyShelf: some View {
        ContentUnavailableView {
            Label("No Coffees", systemImage: CJSymbol.Navigation.coffee)
        } description: {
            Text("Add your first coffee to start logging brews.")
        } actions: {
            Button("Add Coffee") {
                sheetCoordinator.present(.addCoffee)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func shelf(selection: Binding<Router.Route?>) -> some View {
        List(selection: selection) {
            ForEach(inStockCoffees) { coffee in
                RouteLink(.coffeeDetails(coffee)) {
                    CoffeeShelfEntryView(coffee: coffee)
                }
                .swipeActions(edge: .leading) {
                    Button("Brew", systemImage: CJSymbol.Action.brew) {
                        sheetCoordinator.present(.brew(coffee, nil))
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button("Refill", systemImage: CJSymbol.Action.refill) {
                        sheetCoordinator.present(.refill(coffee))
                    }

                    Button("Empty", systemImage: CJSymbol.Action.clear) {
                        sheetCoordinator.present(.confirmEmptying(coffee))
                    }
                }
            }

            if !emptyCoffees.isEmpty {
                Section("Previous") {
                    ForEach(emptyCoffees) { coffee in
                        RouteLink(.coffeeDetails(coffee)) {
                            CoffeeShelfEntryView(coffee: coffee)
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Refill", systemImage: CJSymbol.Action.refill) {
                                sheetCoordinator.present(.refill(coffee))
                            }
                        }
                    }
                }
            }
        }
    }
}


#Preview(traits: .sampleData) {
    CoffeeShelfView()
}
