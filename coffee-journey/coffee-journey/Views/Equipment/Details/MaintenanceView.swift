//
//  MaintenanceView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.04.26.
//

import CoffeeCore
import Foundation
import SwiftData
import SwiftUI


struct MaintenanceView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.alertCoordinator) private var alertCoordinator
    @Environment(\.equipmentUseCases) private var equipmentUseCases

    let equipment: Equipment

    @State private var completedStepIDs: Set<PersistentIdentifier> = []
    @State private var isEditingTemplate = false
    // Blocks a second tap until the sheet has closed, so a maintenance is stored only once.
    @State private var isSaving = false
    @State private var didComplete = false

    private var orderedSteps: [MaintenanceTemplateStep] {
        (equipment.maintenanceTemplate?.steps ?? []).sorted(by: { $0.sortOrder < $1.sortOrder })
    }

    private var allStepsDone: Bool {
        !orderedSteps.isEmpty && orderedSteps.allSatisfy { completedStepIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            Form {
                ForEach(orderedSteps) { step in
                    ChecklistRow(
                        title: step.title,
                        notes: step.notes,
                        isDone: completedStepIDs.contains(step.id)
                    ) {
                        if completedStepIDs.contains(step.id) {
                            completedStepIDs.remove(step.id)
                        } else {
                            completedStepIDs.insert(step.id)
                        }
                    }
                }
            }
            .navigationTitle("Maintenance Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        sheetCoordinator.dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit", systemImage: "pencil") {
                        isEditingTemplate = true
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    submit()
                } label: {
                    Label {
                        Text("Complete Maintenance")
                    } icon: {
                        Image(systemName: allStepsDone ? "checkmark" : CJSymbol.Equipment.maintenance)
                            .contentTransition(.symbolEffect(.replace))
                            .animationUnlessReduceMotion(.default, value: allStepsDone)
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                }
                .disabled(completedStepIDs.isEmpty || isSaving)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
            }
            .navigationDestination(isPresented: $isEditingTemplate) {
                MaintenanceTemplateForm(equipment: equipment)
            }
        }
        // Played after the save succeeds, so a failed save never feels successful.
        .sensoryFeedback(.success, trigger: didComplete)
    }
    
    private func submit() {
        guard !isSaving else { return }
        isSaving = true
        // The history keeps the order of the checklist.
        let completedSteps = orderedSteps
            .filter { completedStepIDs.contains($0.id) }
            .map(\.title)
        let uncompletedSteps = orderedSteps
            .filter { !completedStepIDs.contains($0.id) }
            .map(\.title)

        Task {
            do {
                _ = try await equipmentUseCases.performMaintenance(equipment, completedSteps, uncompletedSteps)
                didComplete = true
                sheetCoordinator.dismiss()
            } catch {
                isSaving = false
                alertCoordinator.show(error)
            }
        }
    }
}


#if DEBUG

#Preview(traits: .sampleData) {
    @Previewable @Query(filter: #Predicate<Equipment> { $0.maintenanceTemplate != nil }) var equipment: [Equipment]

    MaintenanceView(equipment: equipment.first!)
}

#endif
