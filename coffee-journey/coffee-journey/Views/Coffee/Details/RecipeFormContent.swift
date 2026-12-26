//
//  RecipeFormContent.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 25.02.26.
//
import CoffeeCore
import SwiftUI
import SwiftData


/// Shared form body used by both RecipeFormView and SetupRecipeView.
/// The values live in a `RecipeDraft` owned by the presenting form.
struct RecipeFormContent: View {
    @Query(filter: Equipment.isBrewer) private var brewers: [Equipment]
    @Query(filter: Equipment.isGrinder) private var grinders: [Equipment]

    @Binding var draft: RecipeDraft
    // An existing recipe keeps its brewer and grinder, so they are shown but cannot be picked.
    var isEquipmentFixed: Bool = false
    var isDuplicate: Bool = false

    private var grindStep: Double { draft.grinder?.grindStep ?? RecipeConstants.GrindSetting.steppedStep }
    private var grindDigits: Int { draft.grinder?.grindFractionDigits ?? 0 }

    var body: some View {
        Form {
            if isEquipmentFixed {
                fixedEquipmentSection
            } else {
                equipmentPickerSection
            }

            Section("Preparation") {
                Stepper("Beans: \(draft.amountBeans, format: .number.precision(.fractionLength(1))) \(RecipeConstants.Beans.unit)",
                        value: $draft.amountBeans,
                        in: RecipeConstants.Beans.range,
                        step: RecipeConstants.Beans.step)

                Stepper("Grind Setting: \(draft.grindSetting, format: .number.precision(.fractionLength(grindDigits)))",
                        value: $draft.grindSetting,
                        in: RecipeConstants.GrindSetting.range,
                        step: grindStep)
            }

            Section("Process") {
                Stepper("Temperature: \(draft.temperature, format: .number) \(RecipeConstants.Temperature.unit)",
                        value: $draft.temperature,
                        in: RecipeConstants.Temperature.range,
                        step: RecipeConstants.Temperature.step)

                Stepper("Extraction Time: \(draft.extractionTime, format: .number) \(RecipeConstants.ExtractionTime.unit)",
                        value: $draft.extractionTime,
                        in: RecipeConstants.ExtractionTime.range,
                        step: RecipeConstants.ExtractionTime.step)
            }

            Section("Output") {
                Stepper("Output: \(draft.output, format: .number.precision(.fractionLength(1))) \(RecipeConstants.Output.unit)",
                        value: $draft.output,
                        in: RecipeConstants.Output.range,
                        step: RecipeConstants.Output.step)
            }
        }
    }

    private var fixedEquipmentSection: some View {
        Section {
            LabeledContent("Brewer", value: draft.brewer?.name ?? String(localized: "Unknown Brewer"))
            LabeledContent("Grinder", value: draft.grinder?.name ?? String(localized: "Unknown Grinder"))
        } footer: {
            if draft.brewer == nil || draft.grinder == nil {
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
                Picker("Brewer", selection: $draft.brewer) {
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
                Picker("Grinder", selection: $draft.grinder) {
                    Text("Select…")
                        .tag(nil as Equipment?)
                    ForEach(grinders) { grinder in
                        Text(grinder.name)
                            .tag(grinder as Equipment?)
                    }
                }
                .onChange(of: draft.grinder) { _, newGrinder in
                    guard let newGrinder else { return }
                    draft.grindSetting = newGrinder.startingGrindSetting
                }
            }

            if isDuplicate {
                Text("A recipe for this brewer and grinder already exists")
                    .foregroundStyle(.red)
            }
        }
    }
}
