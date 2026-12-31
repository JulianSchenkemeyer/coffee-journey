//
//  MaintenanceHistorySection.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI
import SwiftData


/// The latest maintenances, with a button to the full history.
struct MaintenanceHistorySection: View {
    @Environment(\.router) private var router

    let equipment: Equipment
    let entries: [EquipmentStatistics.MaintenanceEntry]

    private static let shownCount = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Maintenance History")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                if entries.count > Self.shownCount {
                    Button("See All") {
                        router.navigate(to: .maintenanceHistory(equipment))
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                if entries.isEmpty {
                    Text("Completed maintenances appear here.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                ForEach(entries.prefix(Self.shownCount)) { entry in
                    if entry.id != entries.first?.id {
                        Divider()
                    }
                    MaintenanceEntryRow(entry: entry, countsUses: equipment.countsUses)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}


/// One completed maintenance: its date and the distance to the one before. A tap shows the steps
/// that were done, because they are mostly the same each time.
struct MaintenanceEntryRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let entry: EquipmentStatistics.MaintenanceEntry
    let countsUses: Bool

    @State private var isExpanded: Bool

    init(entry: EquipmentStatistics.MaintenanceEntry, countsUses: Bool, startsExpanded: Bool = false) {
        self.entry = entry
        self.countsUses = countsUses
        _isExpanded = State(initialValue: startsExpanded)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(reduceMotion ? nil : .default) { isExpanded.toggle() }
            } label: {
                header
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? Text("Expanded") : Text("Collapsed"))

            if isExpanded {
                VStack(alignment: .leading, spacing: 6) {
                    // A step can be on the checklist twice, so its position identifies it.
                    ForEach(Array(entry.completedSteps.enumerated()), id: \.offset) { _, step in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Image(systemName: "checkmark")
                                .imageScale(.small)
                                .foregroundStyle(Color.accentColor)
                                .accessibilityHidden(true)
                            Text(step)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .font(.subheadline)
                .transition(.opacity)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.date, format: .dateTime.day().month().year())
                distance
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Text("^[\(entry.completedSteps.count) step](inflect: true)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Image(systemName: "chevron.down")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .rotationEffect(.degrees(isExpanded ? -180 : 0))
                .accessibilityHidden(true)
        }
        .monospacedDigit()
        .contentShape(.rect)
    }

    private var distance: Text {
        guard let distance = entry.sincePrevious else { return Text("First maintenance") }
        return countsUses
            ? Text("after ^[\(distance) brew](inflect: true)")
            : Text("after ^[\(distance) day](inflect: true)")
    }
}


#Preview(traits: .sampleData) {
    @Previewable @Query(sort: \Equipment.name) var equipment: [Equipment]

    NavigationStack {
        ScrollView {
            VStack(spacing: 24) {
                ForEach(equipment) { item in
                    MaintenanceHistorySection(equipment: item, entries: EquipmentStatistics(equipment: item).maintenance.entries)
                }
            }
            .padding(24)
        }
    }
}
