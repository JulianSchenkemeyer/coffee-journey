//
//  MaintenanceView.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.04.26.
//

import Foundation
import SwiftData
import SwiftUI


struct MaintenanceView: View {
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.alertCoordinator) private var alertCoordinator
    @Environment(\.equipmentUseCases) private var equipmentUseCases
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var maintenanceTemplate: MaintenanceTemplate?

    @State private var completedStepIDs: Set<PersistentIdentifier> = []
    @State private var isEditingTemplate = false
    @State private var didComplete = false

    var orderedSteps: [MaintenanceTemplateStep] {
        guard let maintenanceTemplate else { return [] }
        return maintenanceTemplate.steps.sorted(by: { $0.sortOrder < $1.sortOrder })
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
                ToolbarItem(placement: .topBarLeading) {
                    Button("Edit", systemImage: "pencil") {
                        guard maintenanceTemplate != nil else { return }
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
                            .animation(reduceMotion ? nil : .default, value: allStepsDone)
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                }
                .disabled(completedStepIDs.isEmpty)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(maintenanceTemplate == nil)
                .padding()
            }
            .navigationDestination(isPresented: $isEditingTemplate) {
                if let template = maintenanceTemplate {
                    MaintenanceTemplateForm(template: template)
                }
            }
        }
        // Played after the save succeeds, so a failed save never feels successful.
        .sensoryFeedback(.success, trigger: didComplete) { _, new in new }
    }
    
    private func submit() {
        guard let template = maintenanceTemplate, let equipment = template.equipment else { return }
        let completedSteps = template.steps
            .filter { completedStepIDs.contains($0.id) }
            .map(\.title)
        let uncompletedSteps = template.steps
            .filter { !completedStepIDs.contains($0.id) }
            .map(\.title)

        Task {
            do {
                _ = try await equipmentUseCases.performMaintenance(equipment, completedSteps, uncompletedSteps)
                didComplete = true
                sheetCoordinator.dismiss()
            } catch {
                alertCoordinator.show(error)
            }
        }
    }
}


#Preview {
    MaintenanceView(maintenanceTemplate: MaintenanceTemplate(
        title: "Espresso Machine",
        equipment: nil,
        steps: [
            MaintenanceTemplateStep(title: "Backflush with water", notes: "", sortOrder: 0),
            MaintenanceTemplateStep(title: "Backflush with cleaner", notes: "Use Cafiza", sortOrder: 1),
            MaintenanceTemplateStep(title: "Rinse group head", notes: "", sortOrder: 2),
        ]
    ))
}
