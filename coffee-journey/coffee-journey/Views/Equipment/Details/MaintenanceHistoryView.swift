//
//  MaintenanceHistoryView.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI
import SwiftData
import CoffeeSampleData


/// Every recorded maintenance of one piece of equipment, newest first.
struct MaintenanceHistoryView: View {
    let equipment: Equipment

    var body: some View {
        let entries = EquipmentStatistics(equipment: equipment).maintenance.entries

        List(entries) { entry in
            MaintenanceEntryRow(entry: entry, countsUses: equipment.countsUses, startsExpanded: true)
        }
        .overlay {
            if entries.isEmpty {
                ContentUnavailableView("No Maintenance", systemImage: CJSymbol.Equipment.maintenance,
                                       description: Text("Completed maintenances appear here."))
            }
        }
        .navigationTitle("Maintenance History")
        .navigationSubtitle(equipment.name)
    }
}


#Preview(traits: .sampleData) {
    @Previewable @Query(filter: #Predicate<Equipment> { $0.name == "C40 + Red Cilx" }) var equipment: [Equipment]

    NavigationStack {
        if let grinder = equipment.first {
            MaintenanceHistoryView(equipment: grinder)
        }
    }
}

#Preview("Empty", traits: .sampleData) {
    NavigationStack {
        MaintenanceHistoryView(equipment: .Mock.kettle)
    }
}
