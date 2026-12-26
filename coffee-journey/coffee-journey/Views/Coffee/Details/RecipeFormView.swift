//
//  RecipeFormView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//
import CoffeeCore
import Foundation
import SwiftUI
import SwiftData


struct RecipeFormView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.recipeUseCases) private var recipeUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator

    var coffee: Coffee
    var recipe: Recipe?

    @State private var draft: RecipeDraft

    init(coffee: Coffee, recipe: Recipe? = nil) {
        self.coffee = coffee
        self.recipe = recipe
        draft = recipe.map(RecipeDraft.init(recipe:)) ?? RecipeDraft()
    }

    var body: some View {
        NavigationStack {
            RecipeFormContent(
                draft: $draft,
                isEquipmentFixed: isEditMode,
                isDuplicate: isDuplicate
            )
            .navigationTitle(isEditMode ? "Edit Recipe" : "New Recipe")
            .navigationBarTitleDisplayMode(.inline)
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

    private var isEditMode: Bool { recipe != nil }

    private var isDuplicate: Bool { !isEditMode && draft.isDuplicate(in: coffee) }

    private var isFormValid: Bool { draft.isComplete && !isDuplicate }

    private func submit() {
        guard isFormValid, let createRequest = draft.createRequest(for: coffee) else { return }

        do {
            if let recipe {
                _ = try recipeUseCases.update(recipe, draft.updateRequest(for: recipe))
            } else {
                _ = try recipeUseCases.create(createRequest)
            }
            sheetCoordinator.dismiss()
        } catch {
            alertCoordinator.show(error)
        }
    }
}


#if DEBUG

#Preview("Create New Recipe", traits: .sampleData) {
    @Previewable @Query var coffees: [Coffee]
    return RecipeFormView(coffee: coffees.first!)
}

#Preview("Edit Existing Recipe", traits: .sampleData) {
    @Previewable @Query var coffees: [Coffee]
    let coffee = coffees.first!
    return RecipeFormView(coffee: coffee, recipe: coffee.recipes.first!)
}

#endif
