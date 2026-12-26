//
//  AddEquipmentFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 31.10.25.
//


import Foundation
import SwiftUI

struct EquipmentFormView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.equipmentUseCases) private var equipmentUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator
    
    var equipment: Equipment?

    @State private var name: String
    @State private var brand: String
    @State private var type: EquipmentType
    @State private var isStepless: Bool
    @State private var startingPoint: Double
    @State private var notes: String

    init(equipment: Equipment? = nil) {
        self.equipment = equipment
        name = equipment?.name ?? ""
        brand = equipment?.brand ?? ""
        type = equipment?.type ?? .machine
        isStepless = equipment?.grinderOptions?.isStepless ?? false
        startingPoint = equipment?.startingGrindSetting ?? RecipeConstants.GrindSetting.defaultValue
        notes = equipment?.notes ?? ""
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()

                    TextField("Brand", text: $brand)
                        .textInputAutocapitalization(.words)
                    
                    Picker("Type", selection: $type) {
                        ForEach(selectableTypes, id: \.self) { category in
                            Text(category.description.capitalized).tag(category)
                        }
                    }
                    .disabled(selectableTypes.count == 1)
                    
                    if type == .grinder {
                        Toggle(isOn: $isStepless) {
                            Text("Is stepless?")
                        }
                        .onChange(of: isStepless) { _, isStepless in
                            // The stepped display hides decimals, so a leftover one would be saved unseen.
                            if !isStepless { startingPoint = startingPoint.rounded() }
                        }
                        
                        Stepper("Starting Point: \(startingPoint, format: .number.precision(.fractionLength(isStepless ? 1 : 0)))",
                                value: $startingPoint,
                                in: RecipeConstants.GrindSetting.range,
                                step: isStepless ? RecipeConstants.GrindSetting.steplessStep : RecipeConstants.GrindSetting.steppedStep)
                    }
                } header: {
                    Text("Details")
                } footer: {
                    if selectableTypes.count == 1 {
                        Text("The type can't be changed while recipes use this equipment.")
                    }
                }

                Section("Notes") {
                    TextField("Tasting notes, brew methods, etc.", text: $notes, axis: .vertical)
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
                        .disabled(!isFormValid)
                }
            }
        }
    }

    private var selectableTypes: [EquipmentType] {
        equipment?.selectableTypes ?? EquipmentType.allCases
    }

    private var isNameValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var isFormValid: Bool {
        guard isNameValid else { return false }
        return true
    }

    private func submit() {
        guard isFormValid else { return }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBrand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        // Only grinders carry options; retyping a grinder clears them.
        let grinderOptions = type == .grinder
            ? GrinderOptions(isStepless: isStepless, startingPoint: startingPoint)
            : nil
        
        do {
            if let equipment {
                let request = UpdateEquipmentRequest(
                    name: trimmedName,
                    brand: trimmedBrand,
                    type: type,
                    notes: notes,
                    grinderOptions: grinderOptions
                )
                _ = try equipmentUseCases.update(equipment, request)
            } else {
                let request = CreateEquipmentRequest(
                    name: trimmedName,
                    brand: trimmedBrand,
                    type: type,
                    notes: notes,
                    grinderOptions: grinderOptions
                )
                _ = try equipmentUseCases.create(request)
            }
            sheetCoordinator.dismiss()
        } catch {
            alertCoordinator.show(error)
        }
    }
}

#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    EquipmentFormView()
}

#endif
