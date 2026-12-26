//
//  RecipeActions.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI


// Edit and delete swipe actions for a recipe row; the remaining actions live on the recipe's detail page.
private struct RecipeActionsModifier: ViewModifier {
    @Environment(\.sheetCoordinator) private var sheetCoordinator

    let coffee: Coffee
    let recipe: Recipe

    @State private var showDeleteConfirmation = false

    func body(content: Content) -> some View {
        content
            .swipeActions {
                // Not `role: .destructive`, which would remove the row before the confirmation is answered.
                Button("Delete", systemImage: CJSymbol.Action.delete) {
                    showDeleteConfirmation = true
                }
                .tint(.red)

                Button("Edit", systemImage: CJSymbol.Action.edit) {
                    sheetCoordinator.present(.editRecipe(coffee, recipe))
                }
                .tint(.accentColor)
            }
            .deleteRecipeConfirmation(recipe, isPresented: $showDeleteConfirmation)
    }
}


// Asks before deleting a recipe, then deletes it.
private struct DeleteRecipeConfirmation: ViewModifier {
    @Environment(\.recipeUseCases) private var recipeUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator

    let recipe: Recipe
    @Binding var isPresented: Bool
    let onDelete: () -> Void

    func body(content: Content) -> some View {
        content
            .alert("Delete this recipe?", isPresented: $isPresented) {
                Button("Delete", role: .destructive) {
                    do {
                        try recipeUseCases.delete(recipe)
                        onDelete()
                    } catch {
                        alertCoordinator.show(error)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("\(recipe.equipmentPairName) will be permanently deleted.")
            }
    }
}


extension View {
    func deleteRecipeConfirmation(
        _ recipe: Recipe,
        isPresented: Binding<Bool>,
        onDelete: @escaping () -> Void = {}
    ) -> some View {
        modifier(DeleteRecipeConfirmation(recipe: recipe, isPresented: isPresented, onDelete: onDelete))
    }

    func recipeActions(coffee: Coffee, recipe: Recipe) -> some View {
        modifier(RecipeActionsModifier(coffee: coffee, recipe: recipe))
    }
}
