//
//  EquipmentShelfEntryView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 21.09.26.
//

import CoffeeCore
import SwiftUI
#if DEBUG
import CoffeeSampleData
#endif


struct EquipmentShelfEntryView: View {

    var equipment: Equipment

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(equipment.name)
                    .font(.title3)
                    .fontDesign(.serif)
                Text(equipment.brand)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: CJSymbol.Equipment.maintenance)
                        .imageScale(.small)
                        .accessibilityHidden(true)
                    lastMaintained
                }
                .foregroundStyle(.secondary)
                Text("^[\(uses) use](inflect: true)")
                    .fontWeight(.semibold)
                    .contentTransition(.numericText(value: Double(uses)))
            }
        }
        .font(.subheadline)
        .animationAfterSheet(value: uses)
    }

    private var uses: Int { equipment.usesSinceLastMaintenance ?? 0 }

    private var lastMaintained: Text {
        if let lastMaintenance = equipment.lastMaintenance {
            Text(lastMaintenance.formatted(
                Date.RelativeFormatStyle(presentation: .named, capitalizationContext: .beginningOfSentence)
            ))
        } else {
            Text("Never maintained")
        }
    }
}

#if DEBUG

#Preview {
    EquipmentShelfEntryView(equipment: Equipment.Mock.leverMachine)
    EquipmentShelfEntryView(equipment: Equipment.Mock.kettle)
}

#endif
