//
//  SetupRecipeView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 25.02.26.
//
import CoffeeCore
import Foundation
import SwiftUI
import SwiftData


/// Inline recipe setup form presented after creating a new coffee.
/// Lives within AddCoffeeModalView's NavigationStack, not as a standalone sheet.
struct SetupRecipeView: View {
    @Environment(\.recipeUseCases) private var recipeUseCases
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.alertCoordinator) private var alertCoordinator

    var coffee: Coffee

    @State private var draft = RecipeDraft()

    var body: some View {
        RecipeFormContent(draft: $draft)
        .navigationTitle("Set Up Recipe")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Skip") {
                    sheetCoordinator.dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { submit() }
                    .disabled(!draft.isComplete)
            }
        }
    }

    private func submit() {
        guard let request = draft.createRequest(for: coffee) else { return }

        do {
            _ = try recipeUseCases.create(request)
            sheetCoordinator.dismiss()
        } catch {
            alertCoordinator.show(error)
        }
    }
}


#if DEBUG

#Preview(traits: .sampleData) {
    @Previewable @Query var coffees: [Coffee]
    @Previewable @State var isPresented = true
    Color.clear.sheet(isPresented: $isPresented) {
        NavigationStack {
            SetupRecipeView(coffee: coffees.first!)
        }
    }
}

#endif
