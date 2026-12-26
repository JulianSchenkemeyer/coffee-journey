//
//  CoffeeEditView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 21.06.26.
//

import CoffeeCore
import SwiftUI


/// Pushed editing screen for an existing coffee. Reuses the presentational
/// `CoffeeFormView`; amount and roast date are not editable here.
struct CoffeeEditView: View {
    @Environment(\.router) private var router
    @Environment(\.coffeeUseCases) private var coffeeUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator

    let coffee: Coffee

    @State private var draft: CoffeeDraft
    @State private var isDuplicate = false

    // Not loaded in `onAppear`, which runs again after a tab switch and would discard unsaved edits.
    init(coffee: Coffee) {
        self.coffee = coffee
        draft = CoffeeDraft(coffee: coffee)
    }

    var body: some View {
        CoffeeFormView(draft: $draft, isDuplicate: $isDuplicate, coffee: coffee)
            .navigationTitle("Edit Coffee")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { submit() }
                        .disabled(!isFormValid)
                }
            }
    }

    private var isFormValid: Bool { draft.isComplete && !isDuplicate }

    private func submit() {
        guard isFormValid else { return }

        do {
            _ = try coffeeUseCases.update(coffee, draft.updateRequest)
            router.navigateBack()
        } catch {
            alertCoordinator.show(error)
        }
    }
}
