//
//  EquipmentShelfView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 17.11.25.
//

//
//  CoffeeShelfView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 01.11.25.
//

import Foundation
import SwiftUI
import SwiftData


struct EquipmentShelfView: View {
    @Environment(\.router) private var router
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.sheetNamespace) private var sheetNamespace
    /// Previews only — the environment value is nil outside SheetCoordinatorView.
    @Namespace private var fallbackSheetNamespace

    @State private var searchTerm = ""

    @Query var equipment: [Equipment] = []
    
    var body: some View {
        @Bindable var router = router

        NavigationSplitView {
            Group {
                if searchTerm.isEmpty && equipment.isEmpty {
                    emptyShelf
                } else if searchTerm.isEmpty {
                    shelf(selection: $router.selection)
                } else {
                    // Queries the store through `Equipment.search(for:)`, so results are flat
                    // rather than grouped by type.
                    SearchResultsView(searchTerm: searchTerm,
                                      renderer: EquipmentRowRenderer(),
                                      selection: $router.selection)
                }
            }
            .cornerLightBackground()
            .navigationTitle("Equipment Shelf")
            .searchable(text: $searchTerm, placement: .navigationBarDrawer, prompt: "Search Equipment")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add Equipment", systemImage: CJSymbol.Action.add) {
                        sheetCoordinator.present(.addEquipment(nil), from: .addEquipment)
                    }
                }
                .sheetZoomSource(.addEquipment, in: sheetNamespace ?? fallbackSheetNamespace)
            }
        } detail: {
            RouterView()
        }
        .cornerLightTint(for: router.selection)
    }

    private var emptyShelf: some View {
        ContentUnavailableView {
            Label("No Equipment", systemImage: CJSymbol.Navigation.equipment)
        } description: {
            Text("Add a brewer and a grinder to create recipes.")
        } actions: {
            Button("Add Equipment") {
                sheetCoordinator.present(.addEquipment(nil))
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func shelf(selection: Binding<Router.Route?>) -> some View {
        let groupedEquipment = Dictionary(grouping: equipment, by: \.type)

        return List(EquipmentType.allCases, id: \.self, selection: selection) { type in
            if let items = groupedEquipment[type] {
                Section {
                    ForEach(items) { item in
                        RouteLink(.equipmentDetails(item)) {
                            EquipmentShelfEntryView(equipment: item)
                        }
                    }
                } header: {
                    Label(type.description.capitalized, systemImage: type.symbol)
                }
            }
        }
    }
}


#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    EquipmentShelfView()
}

#endif
