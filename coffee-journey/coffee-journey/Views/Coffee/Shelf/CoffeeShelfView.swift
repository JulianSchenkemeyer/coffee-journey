//
//  CoffeeShelfView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 01.11.25.
//

import Foundation
import SwiftUI
import SwiftData


struct CoffeeShelfView: View {
    static var oneYearAgo = Date.oneYearAgo
    
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.router) private var router
    @Environment(\.sheetNamespace) private var sheetNamespace
    /// Previews only — the environment value is nil outside SheetCoordinatorView.
    @Namespace private var fallbackSheetNamespace

    @State private var searchTerm = ""
    
    @Query(
        filter: #Predicate<Coffee> { $0.amountLeft > 0 },
        sort: [SortDescriptor(\Coffee.lastRefill, order: .forward),
               SortDescriptor(\Coffee.amountLeft, order: .reverse)]
    ) private var inStockCoffees: [Coffee]

    @Query(
        filter: #Predicate<Coffee> {
            $0.amountLeft == 0 && $0.lastRefill >= oneYearAgo
        },
        sort: [SortDescriptor(\Coffee.lastRefill, order: .reverse)]
    ) private var emptyCoffees: [Coffee]
    
    
    var isLowOnCoffee: Bool {
        inStockCoffees.reduce(0) { $0 + $1.amountLeft } < CoffeeConstants.Amount.lowThreshold
    }

    var body: some View {
        @Bindable var router = router

        NavigationSplitView {
            Group {
                if searchTerm.isEmpty {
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
                    .listRowBackground(
                        UnevenRoundedRectangle(cornerRadii: previousRowCorners(for: coffee), style: .continuous)
                            .fill(Color.secondary.opacity(0.15))
                    )
                }
            }
        }
    }

    /// Rounds only the outer corners, so the previous coffees read as one card.
    private func previousRowCorners(for coffee: Coffee) -> RectangleCornerRadii {
        let radius: CGFloat = 16
        let top = coffee.id == emptyCoffees.first?.id ? radius : 0
        let bottom = coffee.id == emptyCoffees.last?.id ? radius : 0
        return RectangleCornerRadii(topLeading: top, bottomLeading: bottom,
                                    bottomTrailing: bottom, topTrailing: top)
    }
}


#Preview(traits: .modifier(SampleDataModifier())) {
    CoffeeShelfView()
}

