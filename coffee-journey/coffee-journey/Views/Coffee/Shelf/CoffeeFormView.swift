//
//  CoffeeFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 28.10.25.
//

import CoffeeCore
import SwiftUI


/// Shared by the forms for adding and editing a coffee.
struct CoffeeFormView: View {
    @Environment(\.coffeeUseCases) private var coffeeUseCases

    @Binding var draft: CoffeeDraft
    /// Kept here instead of queried on every read, so typing notes doesn't fetch from the store.
    @Binding var isDuplicate: Bool
    /// The coffee being edited, or nil when one is added. Its amount and roast date can't be edited.
    var coffee: Coffee?

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $draft.name)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()

                TextField("Roaster", text: $draft.roaster)
                    .textInputAutocapitalization(.words)

                if isDuplicate {
                    Text("A coffee with this name and roaster already exists")
                        .foregroundStyle(.red)
                }
            }

            Section("Roast") {
                Picker("Roast Category", selection: $draft.roastCategory) {
                    ForEach(RoastCategory.allCases, id: \.self) { category in
                        Text(category.rawValue.capitalized).tag(category)
                    }
                }
                if coffee == nil {
                    Stepper("Amount: \(draft.amount, format: .number.precision(.fractionLength(0...1))) g", value: $draft.amount,
                            in: CoffeeConstants.Amount.range,
                            step: CoffeeConstants.Amount.step)

                    DatePicker("Roast Date", selection: $draft.roastDate, in: ...Date.now, displayedComponents: .date)
                }
            }

            Section("Rating") {
                HStack {
                    Slider(value: $draft.rating, in: CoffeeConstants.Rating.range, step: CoffeeConstants.Rating.step) {
                        Text(draft.rating, format: .number.precision(.fractionLength(1)))
                    }

                    Text(draft.rating, format: .number.precision(.fractionLength(1)))
                        .monospacedDigit()
                        .frame(minWidth: 44, alignment: .trailing)
                }
            }

            Section("Notes") {
                TextField("Tasting notes, brew methods, etc.", text: $draft.notes, axis: .vertical)
                    .multilineTextAlignment(.leading)
                    .frame(minHeight: 120, alignment: .topLeading)
                    .lineLimit(5, reservesSpace: true)
            }
        }
        .onChange(of: [draft.name, draft.roaster], initial: true) {
            // If the check fails, the form stays usable. The use case checks again when saving.
            isDuplicate = (try? coffeeUseCases.checkExists(draft.name, draft.roaster, coffee)) ?? false
        }
    }
}


#if DEBUG

#Preview(traits: .sampleData) {
    @Previewable @State var draft = CoffeeDraft(name: "Ethiopia Yirgacheffe", roaster: "Local Roaster")
    @Previewable @State var isDuplicate = false

    NavigationStack {
        CoffeeFormView(draft: $draft, isDuplicate: $isDuplicate)
    }
}

#endif
