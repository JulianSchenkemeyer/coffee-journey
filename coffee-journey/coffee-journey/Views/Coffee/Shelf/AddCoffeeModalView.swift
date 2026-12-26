//
//  AddCoffeeModalView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 28.10.25.
//

import CoffeeCore
import Foundation
import SwiftUI

struct AddCoffeeModalView: View {
    private enum Stage {
        case details
        case recipe

        var contentTransition: AnyTransition {
            switch self {
            case .details:
                .move(edge: .leading)
            case .recipe:
                .move(edge: .trailing)
            }
        }
    }

    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.coffeeUseCases) private var coffeeUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator

    @State private var stage: Stage = .details

    @State private var draft = CoffeeDraft()
    @State private var isDuplicate = false
    @State private var createdCoffee: Coffee?

    var body: some View {
        NavigationStack {
            VStack {
                switch stage {
                case .details:
                    CoffeeFormView(draft: $draft, isDuplicate: $isDuplicate)
                        .navigationTitle("Add Coffee")
                        .transition(stage.contentTransition)

                case .recipe:
                    if let createdCoffee {
                        SetupRecipeView(coffee: createdCoffee)
                            .transition(stage.contentTransition)
                    }
                }
            }
            .toolbar {
                if stage == .details {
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
    }

    private var isFormValid: Bool { draft.isComplete && !isDuplicate }

    private func submit() {
        guard isFormValid else { return }

        do {
            createdCoffee = try coffeeUseCases.create(draft.createRequest)
            withAnimation { stage = .recipe }
        } catch {
            alertCoordinator.show(error)
        }
    }
}

#if DEBUG

#Preview(traits: .sampleData) {
    AddCoffeeModalView()
}

#endif
