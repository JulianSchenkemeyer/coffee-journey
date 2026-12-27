//
//  ConfirmEmptyingBeansModalView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 14.03.26.
//

import CoffeeCore
import Foundation
import SwiftUI
import SwiftData


struct ConfirmEmptyingModalView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.alertCoordinator) private var alertCoordinator
    @Environment(\.coffeeUseCases) private var coffeeUseCases
    
    let coffee: Coffee
    
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text(coffee.name)
                    .font(.title2)
                    .fontDesign(.serif)
                    .foregroundStyle(.secondary)

                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    GridRow {
                        Text("Beans Left:")
                        Text("\(coffee.amountLeft, format: .number.precision(.fractionLength(1))) g")
                        Image(systemName: "arrow.right")
                        Text("\(0.0, format: .number.precision(.fractionLength(1))) g")
                    }
                }
            }
            .navigationTitle("Confirm Emptying")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        sheetCoordinator.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        do {
                            _ = try coffeeUseCases.empty(coffee)
                            sheetCoordinator.dismiss()
                        } catch {
                            alertCoordinator.show(error)
                        }
                    }
                }
            }
            
        }
    }
}


#Preview(traits: .sampleData) {
    // Found by name, so that it stays the same coffee when its amount changes.
    @Previewable @Query(filter: #Predicate<Coffee> { $0.name == "Apas" }) var coffees: [Coffee]

    Text("test")
        .sheet(isPresented: .constant(true)) {
            if let coffee = coffees.first {
                ConfirmEmptyingModalView(coffee: coffee)
                    .presentationDetents([.fraction(0.25)])
            }
        }
}
