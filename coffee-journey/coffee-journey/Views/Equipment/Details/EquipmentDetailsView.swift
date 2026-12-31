//
//  EquipmentDetailsView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.02.26.
//
import CoffeeCore
import SwiftUI
import SwiftData
import CoffeeSampleData


struct EquipmentDetailsView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.alertCoordinator) private var alertCoordinator
    @Environment(\.router) private var router
    @Environment(\.equipmentUseCases) private var equipmentUseCases

    let equipment: Equipment
    
    @State private var showDeleteConfirmation = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                // Its own view, so that opening the alert doesn't go through all brews again.
                EquipmentSummary(equipment: equipment)

                if !equipment.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(.headline)

                        Text(equipment.notes)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .navigationTitle(equipment.name)
        .navigationSubtitle(equipment.brand)
        .alert("Delete \(equipment.name)?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                do {
                    try equipmentUseCases.delete(equipment)
                    router.navigateBack()
                } catch {
                    alertCoordinator.show(error)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete this equipment.")
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Add Maintenance", systemImage: equipment.maintenanceTemplate == nil
                       ? CJSymbol.Equipment.addMaintenance
                       : CJSymbol.Equipment.maintenanceInstance) {
                    sheetCoordinator.present(.maintenance(equipment))
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Actions", systemImage: "ellipsis") {
                    Button("Edit Equipment", systemImage: CJSymbol.Action.edit) {
                        sheetCoordinator.present(.addEquipment(equipment))
                    }

                    Divider()

                    Button("Delete", systemImage: CJSymbol.Action.delete, role: .destructive) {
                        showDeleteConfirmation = true
                    }
                }
            }
        }
    }
}


private struct EquipmentSummary: View {
    let equipment: Equipment

    var body: some View {
        let statistics = EquipmentStatistics(equipment: equipment)

        VStack(alignment: .leading, spacing: 24) {
            EquipmentHeaderView(equipment: equipment, maintenance: statistics.maintenance)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)

            if !statistics.grindSettings.isEmpty {
                GrindSettingsSection(settings: statistics.grindSettings, fractionDigits: equipment.grindFractionDigits)
            }

            if let brews = statistics.brews {
                EquipmentUsageSection(brews: brews, monthlyUses: statistics.monthlyUses,
                                      maintenanceDates: statistics.maintenance.entries.map(\.date))
            }

            MaintenanceHistorySection(equipment: equipment, entries: statistics.maintenance.entries)
        }
    }
}


// `@Previewable` doesn't work in a preview with arguments, so the query needs its own view.
private struct NamedEquipmentPreview: View {
    let name: String
    @Query private var equipment: [Equipment]

    var body: some View {
        NavigationStack {
            if let match = equipment.first(where: { $0.name == name }) {
                EquipmentDetailsView(equipment: match)
            }
        }
    }
}

#Preview("Sample Equipment", traits: .sampleData, arguments: ["Robot", "LAGOM Casa", "C40 + Red Cilx", "Picopresso"]) { name in
    NamedEquipmentPreview(name: name)
}

#Preview("Without Brews", traits: .sampleData) {
    NavigationStack {
        EquipmentDetailsView(equipment: .Mock.kettle)
    }
}
