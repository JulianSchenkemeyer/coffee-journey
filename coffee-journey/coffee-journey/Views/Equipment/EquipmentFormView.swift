//
//  EquipmentFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 31.10.25.
//


import CoffeeCore
import SwiftUI

struct EquipmentFormView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.equipmentUseCases) private var equipmentUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator
    
    var equipment: Equipment?

    @State private var draft: EquipmentDraft

    init(equipment: Equipment? = nil) {
        self.equipment = equipment
        draft = equipment.map(EquipmentDraft.init(equipment:)) ?? EquipmentDraft()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $draft.name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()

                    TextField("Brand", text: $draft.brand)
                        .textInputAutocapitalization(.words)
                    
                    Picker("Type", selection: $draft.type) {
                        ForEach(selectableTypes, id: \.self) { category in
                            Text(category.description.capitalized).tag(category)
                        }
                    }
                    .disabled(selectableTypes.count == 1)
                    
                    if draft.type == .grinder {
                        Toggle(isOn: $draft.isStepless) {
                            Text("Is stepless?")
                        }
                        
                        Stepper("Starting Point: \(draft.startingPoint, format: .number.precision(.fractionLength(draft.isStepless ? 1 : 0)))",
                                value: $draft.startingPoint,
                                in: RecipeConstants.GrindSetting.range,
                                step: draft.isStepless ? RecipeConstants.GrindSetting.steplessStep : RecipeConstants.GrindSetting.steppedStep)
                    }
                } header: {
                    Text("Details")
                } footer: {
                    if selectableTypes.count == 1 {
                        Text("The type can't be changed while recipes use this equipment.")
                    }
                }

                Section("Notes") {
                    TextField("Tasting notes, brew methods, etc.", text: $draft.notes, axis: .vertical)
                        .multilineTextAlignment(.leading)
                        .frame(minHeight: 120, alignment: .topLeading)
                        .lineLimit(5, reservesSpace: true)
                }
            }
            .navigationTitle(equipment == nil ? "Add Equipment" : "Edit Equipment")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        sheetCoordinator.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { submit() }
                        .disabled(!draft.isComplete)
                }
            }
        }
    }

    private var selectableTypes: [EquipmentType] {
        equipment?.selectableTypes ?? EquipmentType.allCases
    }

    private func submit() {
        guard draft.isComplete else { return }

        do {
            if let equipment {
                _ = try equipmentUseCases.update(equipment, draft.request)
            } else {
                _ = try equipmentUseCases.create(draft.request)
            }
            sheetCoordinator.dismiss()
        } catch {
            alertCoordinator.show(error)
        }
    }
}

#Preview(traits: .sampleData) {
    EquipmentFormView()
}
