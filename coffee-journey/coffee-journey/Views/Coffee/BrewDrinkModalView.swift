//
//  BrewDrinkModalView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 22.11.25.
//

import CoffeeCore
import SwiftUI
import SwiftData


struct BrewDrinkModalView: View {
    private enum Stage {
        case parameters
        case rating
        
        var contentTransition: AnyTransition {
            switch self {
            case .parameters:
                .move(edge: .leading)
            case .rating:
                .move(edge: .trailing)
            }
        }
    }

    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.brewUseCases) private var brewUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator
    @Environment(\.sweetSpotTracker) private var sweetSpotTracker

    let coffee: Coffee

    @State private var stage: Stage = .parameters

    @State private var draft: BrewDraft

    // Blocks a second tap until the sheet has closed, so a brew is stored only once.
    @State private var isSaving = false
    @State private var didSave = false

    // Starts from `recipe`, or the coffee's last used recipe when none is given.
    init(coffee: Coffee, recipe: Recipe? = nil) {
        self.coffee = coffee
        _draft = State(initialValue: BrewDraft(recipe: recipe ?? coffee.lastUsedRecipe))
    }
    

    var body: some View {
        NavigationStack {
            VStack {
                switch stage {
                case .parameters:
                    BrewParameterFormView(coffee: coffee, draft: $draft)
                        .navigationSubtitle("Fine-tune your brew")
                        .transition(stage.contentTransition)
                    
                case .rating:
                    BrewRatingFormView(draft: $draft)
                        .navigationSubtitle("How was it?")
                        .transition(stage.contentTransition)
                }
            }
            .safeAreaInset(edge: .bottom) {
                bottomBar
            }
            .navigationTitle(coffee.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                switch stage {
                case .parameters:
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .cancel) {
                            sheetCoordinator.dismiss()
                        }
                    }

                case .rating:
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Back") {
                            withAnimation { stage = .parameters }
                        }
                        .disabled(isSaving)
                    }
                }
            }
        }
        // Played after the save succeeds, so a failed save never feels successful.
        .sensoryFeedback(.success, trigger: didSave)
    }

    @ViewBuilder private var bottomBar: some View {
        switch stage {
        case .parameters:
            NextButton(draft: $draft) {
                withAnimation { stage = .rating }
            }

        case .rating:
            HStack {
                Button {
                    saveBrew(with: .thumbsDown)
                } label: {
                    Label("Thumbs down", systemImage: "hand.thumbsdown.fill")
                        .labelStyle(.iconOnly)
                        .fontWeight(.semibold)
                        .padding()
                }
                .tint(.semanticNegative)

                Spacer()

                Button {
                    saveBrew(with: .thumbsUp)
                } label: {
                    Label("Thumbs Up", systemImage: "hand.thumbsup.fill")
                        .labelStyle(.iconOnly)
                        .fontWeight(.semibold)
                        .padding()
                }
                .tint(.semanticPositive)
            }
            .buttonStyle(.glassProminent)
            .disabled(isSaving)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
        }
    }

    private func saveBrew(with rating: BrewRating) {
        guard !isSaving, let recipe = draft.recipe, let brew = draft.brew(of: coffee, rating: rating) else { return }
        isSaving = true

        Task {
            do {
                let expansion = try await brewUseCases.brew(coffee, brew, recipe)
                sweetSpotTracker.record(expansion, for: recipe)
                didSave = true
                sheetCoordinator.dismiss()
            } catch {
                isSaving = false
                alertCoordinator.show(error)
            }
        }

    }
}


// A separate view, so that the sheet itself doesn't update with every change of a parameter.
private struct NextButton: View {
    @Binding var draft: BrewDraft
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Next")
                .fontWeight(.semibold)
                .padding(.horizontal, 14)
        }
        .controlSize(.large)
        .buttonStyle(.glassProminent)
        .disabled(!draft.isComplete)
        .padding(.horizontal, 20)
    }
}


#Preview(traits: .sampleData) {
    // Found by name, so that it stays the same coffee when its amount changes.
    @Previewable @Query(filter: #Predicate<Coffee> { $0.name == "Apas" }) var coffees: [Coffee]

    if let coffee = coffees.first {
        BrewDrinkModalView(coffee: coffee)
    }
}
