//
//  RecipeFormContent.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 25.02.26.
//
import SwiftUI
import SwiftData


/// Shared form body used by both RecipeFormView and SetupRecipeView.
/// Owns all form field state and exposes it via bindings.
struct RecipeFormContent: View {
    @Query(filter: Equipment.isBrewer) private var brewers: [Equipment]
    @Query(filter: Equipment.isGrinder) private var grinders: [Equipment]

    @Binding var selectedBrewer: Equipment?
    @Binding var selectedGrinder: Equipment?
    @Binding var temperature: Int
    @Binding var grindSetting: Double
    @Binding var extractionTime: Int
    @Binding var amountBeans: Double
    @Binding var output: Double
    // An existing recipe keeps its brewer and grinder, so they are shown but cannot be picked.
    var isEquipmentFixed: Bool = false
    var isDuplicate: Bool = false

    private var grindStep: Double { selectedGrinder?.grindStep ?? RecipeConstants.GrindSetting.steppedStep }
    private var grindDigits: Int { selectedGrinder?.grindFractionDigits ?? 0 }

    var body: some View {
        Form {
            if isEquipmentFixed {
                fixedEquipmentSection
            } else {
                equipmentPickerSection
            }

            Section("Preparation") {
                Stepper("Beans: \(amountBeans, format: .number.precision(.fractionLength(1))) \(RecipeConstants.Beans.unit)",
                        value: $amountBeans,
                        in: RecipeConstants.Beans.range,
                        step: RecipeConstants.Beans.step)

                Stepper("Grind Setting: \(grindSetting, format: .number.precision(.fractionLength(grindDigits)))",
                        value: $grindSetting,
                        in: RecipeConstants.GrindSetting.range,
                        step: grindStep)
            }

            Section("Process") {
                Stepper("Temperature: \(temperature, format: .number) \(RecipeConstants.Temperature.unit)",
                        value: $temperature,
                        in: RecipeConstants.Temperature.range,
                        step: RecipeConstants.Temperature.step)

                Stepper("Extraction Time: \(extractionTime, format: .number) \(RecipeConstants.ExtractionTime.unit)",
                        value: $extractionTime,
                        in: RecipeConstants.ExtractionTime.range,
                        step: RecipeConstants.ExtractionTime.step)
            }

            Section("Output") {
                Stepper("Output: \(output, format: .number.precision(.fractionLength(1))) \(RecipeConstants.Output.unit)",
                        value: $output,
                        in: RecipeConstants.Output.range,
                        step: RecipeConstants.Output.step)
            }
        }
    }

    private var fixedEquipmentSection: some View {
        Section {
            LabeledContent("Brewer", value: selectedBrewer?.name ?? String(localized: "Unknown Brewer"))
            LabeledContent("Grinder", value: selectedGrinder?.name ?? String(localized: "Unknown Grinder"))
        } footer: {
            if selectedBrewer == nil || selectedGrinder == nil {
                Text("This recipe can't be edited because its equipment was deleted.")
            } else {
                Text("Brewer and grinder can't be changed. Create a new recipe to use other equipment.")
            }
        }
    }

    private var equipmentPickerSection: some View {
        Section {
            if brewers.isEmpty {
                Text("Add a brewer in the Equipment tab first.")
                    .foregroundStyle(.secondary)
            } else {
                Picker("Brewer", selection: $selectedBrewer) {
                    Text("Select…")
                        .tag(nil as Equipment?)
                    ForEach(brewers) { brewer in
                        Text(brewer.name)
                            .tag(brewer as Equipment?)
                    }
                }
            }

            if grinders.isEmpty {
                Text("Add a grinder in the Equipment tab first.")
                    .foregroundStyle(.secondary)
            } else {
                Picker("Grinder", selection: $selectedGrinder) {
                    Text("Select…")
                        .tag(nil as Equipment?)
                    ForEach(grinders) { grinder in
                        Text(grinder.name)
                            .tag(grinder as Equipment?)
                    }
                }
                .onChange(of: selectedGrinder) { _, newGrinder in
                    guard let newGrinder else { return }
                    grindSetting = newGrinder.startingGrindSetting
                }
            }

            if isDuplicate {
                Text("A recipe for this brewer and grinder already exists")
                    .foregroundStyle(.red)
            }
        }
    }
}
