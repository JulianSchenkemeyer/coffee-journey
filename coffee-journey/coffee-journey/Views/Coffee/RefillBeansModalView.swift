//
//  RefillBeansModalView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 23.11.25.
//

import CoffeeCore
import SwiftUI
import SwiftData


struct RefillBeansModalView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.coffeeUseCases) private var coffeeUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator
    
    let coffee: Coffee
    
    @State private var newBeans = CoffeeConstants.Amount.defaultValue
    @State private var roastDate = Date.now
    @State private var keepOld: Bool = true
    @State private var didRefill = false
    
    var body: some View {
        NavigationStack {
            VStack {
                Form {
                    Section {
                        Stepper("Coffee: \(newBeans, format: .number.precision(.fractionLength(0...1))) g",
                                value: $newBeans,
                                in: CoffeeConstants.Amount.refillRange,
                                step: CoffeeConstants.Amount.step)
                        DatePicker("Roast Date", selection: $roastDate, in: ...Date.now, displayedComponents: .date)
                        
                        Toggle(isOn: $keepOld) {
                            Text("Keep Old Beans")
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Button {
                    refillBeans()
                } label: {
                    Label("Refill Beans", systemImage: CJSymbol.Action.refill)
                        .fontWeight(.semibold)
                        .padding()
                }
                .disabled(didRefill)
            }
            .buttonStyle(.glassProminent)
            .frame(maxWidth: .infinity)
            .navigationTitle(coffee.name)
            .navigationSubtitle("Refill your Supply")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .cancel) {
                        sheetCoordinator.dismiss()
                    }
                }
            }
        }
        // Played after the refill succeeds, so a failed refill never feels successful.
        .sensoryFeedback(.success, trigger: didRefill)
    }
    
    private func refillBeans() {
        // The sheet is still visible while it closes, so a second tap would refill again.
        guard !didRefill else { return }

        do {
            let request = RefillRequest(amount: newBeans, roastDate: roastDate, keepsOldBeans: keepOld)
            _ = try coffeeUseCases.refill(coffee, request)
            didRefill = true
            sheetCoordinator.dismiss()
        } catch {
            alertCoordinator.show(error)
        }
    }
}


#Preview(traits: .sampleData) {
    // Found by name, so that it stays the same coffee when its amount changes.
    @Previewable @Query(filter: #Predicate<Coffee> { $0.name == "Apas" }) var coffees: [Coffee]

    if let coffee = coffees.first {
        RefillBeansModalView(coffee: coffee)
    }
}
