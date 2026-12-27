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

    @State private var selectedRecipe: Recipe?
    @State private var usedCoffee = RecipeConstants.Beans.defaultValue
    @State private var grindSetting = RecipeConstants.GrindSetting.defaultValue
    @State private var temperature = RecipeConstants.Temperature.defaultValue
    @State private var extractionTime = RecipeConstants.ExtractionTime.defaultValue
    @State private var output = RecipeConstants.Output.defaultValue
    @State private var taste = RecipeConstants.Taste.defaultValue
    @State private var clarity = RecipeConstants.Clarity.defaultValue

    // Blocks a second tap until the sheet has closed, so a brew is stored only once.
    @State private var isSaving = false
    @State private var didSave = false

    // Starts from `recipe`, or the coffee's last used recipe when none is given.
    init(coffee: Coffee, recipe: Recipe? = nil) {
        self.coffee = coffee
        let last = recipe ?? coffee.lastUsedRecipe
        _selectedRecipe = State(initialValue: last)
        if let last {
            _usedCoffee = State(initialValue: last.amountBeans)
            _grindSetting = State(initialValue: last.grindSetting)
            _temperature = State(initialValue: last.temperature)
            _extractionTime = State(initialValue: last.extractionTime)
            _output = State(initialValue: last.output)
        }
    }
    

    var body: some View {
        NavigationStack {
            VStack {
                switch stage {
                case .parameters:
                    BrewParameterFormView(
                        coffee: coffee,
                        selectedRecipe: $selectedRecipe,
                        usedCoffee: $usedCoffee,
                        grindSetting: $grindSetting,
                        temperature: $temperature,
                        extractionTime: $extractionTime,
                        output: $output
                    )
                    .navigationSubtitle("Fine-tune your brew")
                    .transition(stage.contentTransition)
                    
                case .rating:
                    if let selectedRecipe {
                        BrewRatingFormView(
                            recipe: selectedRecipe,
                            usedCoffee: usedCoffee,
                            grindSetting: grindSetting,
                            temperature: temperature,
                            extractionTime: extractionTime,
                            output: output,
                            taste: $taste,
                            clarity: $clarity
                        )
                        .navigationSubtitle("How was it?")
                        .transition(stage.contentTransition)
                    }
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
            Button {
                withAnimation { stage = .rating }
            } label: {
                Text("Next")
                    .fontWeight(.semibold)
                    .padding(.horizontal, 14)
            }
            .controlSize(.large)
            .buttonStyle(.glassProminent)
            .disabled(selectedRecipe == nil)
            .padding(.horizontal, 20)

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
        guard !isSaving, let selectedRecipe else { return }
        isSaving = true

        let brew = Brew(
            date: .now,
            beanAge: coffee.beanAge,
            amountCoffee: usedCoffee,
            grindSetting: grindSetting,
            temperature: temperature,
            extractionTime: extractionTime,
            taste: Int(taste),
            output: output,
            rating: rating,
            clarity: Int(clarity)
        )

        Task {
            do {
                let expansion = try await brewUseCases.brew(coffee, brew, selectedRecipe)
                sweetSpotTracker.record(expansion, for: selectedRecipe)
                didSave = true
                sheetCoordinator.dismiss()
            } catch {
                isSaving = false
                alertCoordinator.show(error)
            }
        }

    }
}


#Preview(traits: .sampleData) {
    // Found by name, so that it stays the same coffee when its amount changes.
    @Previewable @Query(filter: #Predicate<Coffee> { $0.name == "Apas" }) var coffees: [Coffee]

    if let coffee = coffees.first {
        BrewDrinkModalView(coffee: coffee)
    }
}
