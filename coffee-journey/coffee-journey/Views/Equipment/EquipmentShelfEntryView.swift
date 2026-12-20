//
//  EquipmentShelfEntryView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 21.09.26.
//

import SwiftUI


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
                Text("^[\(equipment.usesSinceLastMaintenance ?? 0) use](inflect: true)")
                    .fontWeight(.semibold)
            }
        }
        .font(.subheadline)
    }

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

#Preview {
    EquipmentShelfEntryView(equipment: Equipment.Mock.leverMachine)
    EquipmentShelfEntryView(equipment: Equipment.Mock.kettle)
}
