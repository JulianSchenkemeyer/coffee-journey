//
//  EquipmentHeaderView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.02.26.
//

import CoffeeCore
import SwiftUI
import SwiftData
import CoffeeSampleData


struct EquipmentHeaderView: View {
    let equipment: Equipment
    let maintenance: EquipmentStatistics.Maintenance

    var body: some View {
        VStack {
            MaintenanceStatus(equipment: equipment, maintenance: maintenance)

            Divider()
                .padding(.horizontal)

            Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 12) {
                GridRow {
                    Label("Type", systemImage: CJSymbol.Equipment.type)
                        .foregroundStyle(.secondary)

                    Spacer()
                        .gridCellUnsizedAxes(.vertical)

                    Text(equipment.type.description.capitalized)
                        .gridColumnAlignment(.trailing)
                }

                GridRow {
                    Label("Brand", systemImage: CJSymbol.Equipment.brand)
                        .foregroundStyle(.secondary)

                    Spacer()
                        .gridCellUnsizedAxes(.vertical)

                    Text(equipment.brand.isEmpty ? "—" : equipment.brand)
                        .gridColumnAlignment(.trailing)
                }
                
                if equipment.countsUses {
                    GridRow {
                        Label("Total Uses", systemImage: CJSymbol.Equipment.uses)
                            .foregroundStyle(.secondary)

                        Spacer()
                            .gridCellUnsizedAxes(.vertical)

                        Text(equipment.totalUses ?? 0, format: .number)
                    }
                }
                
                GridRow {
                    Label("Last Maintenance", systemImage: CJSymbol.Equipment.maintenance)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                        .gridCellUnsizedAxes(.vertical)
                    
                    if let lastMaintenance = equipment.lastMaintenance {
                        Text(lastMaintenance, format: .dateTime.day().month().year())
                            .gridColumnAlignment(.trailing)
                    } else {
                        Text("—")
                            .gridColumnAlignment(.trailing)
                    }
                }
            }
            .font(.callout)
            .frame(maxWidth: .infinity)
        }
    }
}


/// How long ago the last maintenance was, compared with how often it is usually done.
/// Counted in uses, or in days for equipment whose uses aren't counted.
private struct MaintenanceStatus: View {
    let equipment: Equipment
    let maintenance: EquipmentStatistics.Maintenance

    var body: some View {
        VStack(spacing: 4) {
            if let elapsed = maintenance.sinceLast {
                Text(equipment.countsUses ? "^[\(elapsed) use](inflect: true)" : "^[\(elapsed) day](inflect: true)")
                    .font(.title2)
                    .monospaced()
                    .fontWeight(.semibold)
                    .contentTransition(.numericText(value: Double(elapsed)))
                    .animationAfterSheet(value: elapsed)

                Text(equipment.lastMaintenance == nil ? "Never maintained" : "since last maintenance")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if equipment.lastMaintenance != nil, let typical = maintenance.typical {
                    ShareBar(share: Double(elapsed) / Double(typical))
                        .frame(maxWidth: 200)
                        .padding(.top, 4)

                    Text(equipment.countsUses
                         ? "Usually after ≈ ^[\(typical) use](inflect: true)"
                         : "Usually after ≈ ^[\(typical) day](inflect: true)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Never maintained")
                    .font(.title2)
                    .fontWeight(.semibold)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.bottom, 8)
        .accessibilityElement(children: .combine)
    }
}


#Preview(traits: .sampleData) {
    @Previewable @Query(sort: \Equipment.name) var equipment: [Equipment]

    ScrollView {
        VStack(spacing: 40) {
            ForEach(equipment) { item in
                EquipmentHeaderView(equipment: item, maintenance: EquipmentStatistics(equipment: item).maintenance)
            }
            EquipmentHeaderView(equipment: .Mock.kettle, maintenance: EquipmentStatistics(equipment: .Mock.kettle).maintenance)
        }
        .padding(24)
    }
}
