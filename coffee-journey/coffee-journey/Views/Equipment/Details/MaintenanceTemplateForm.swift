//
//  MaintenanceTemplateForm.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 31.03.26.
//

import Foundation
import SwiftUI
import SwiftData


struct MaintenanceTemplateForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.equipmentUseCases) private var equipmentUseCases
    @Environment(\.alertCoordinator) private var alertCoordinator

    let template: MaintenanceTemplate
    
    @State private var steps: [StepItem]
    @FocusState private var focusedStepID: UUID?

    init(template: MaintenanceTemplate) {
        self.template = template
        steps = template.steps
            .sorted { $0.sortOrder < $1.sortOrder }
            .map { StepItem(persistentID: $0.id, title: $0.title, notes: $0.notes) }
    }
    
    var body: some View {
        List {
            Section {
                ForEach($steps) { $step in
                    MaintenanceStepRow(step: $step, isFocused: focusedStepID == step.id)
                        .focused($focusedStepID, equals: step.id)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                deleteStep(id: step.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
                .onMove(perform: moveStep)

                Button {
                    addStep()
                } label: {
                    Label("New Step", systemImage: "plus.circle.fill")
                        .foregroundStyle(.green)
                }
            } footer: {
                if isMissingTitle {
                    Text("Every step needs a title. Swipe left on a step to delete it.")
                }
            }
        }
        .navigationTitle("Maintenance Template")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { submit() }
                    .disabled(isMissingTitle)
            }
        }
    }
    
    private var isMissingTitle: Bool { steps.contains(where: \.isMissingTitle) }

    private func moveStep(from source: IndexSet, to destination: Int) {
        steps.move(fromOffsets: source, toOffset: destination)
    }

    private func deleteStep(id: StepItem.ID) {
        withAnimation {
            steps.removeAll { $0.id == id }
        }
    }

    private func addStep() {
        let newStep = StepItem(title: "", notes: "")
        steps.append(newStep)
        focusedStepID = newStep.id
    }

    private func submit() {
        guard !isMissingTitle else { return }

        let stepData = steps.enumerated().compactMap { index, step -> MaintenanceStepData? in
            guard !step.isUnused else { return nil }
            return MaintenanceStepData(
                id: step.persistentID,
                title: step.trimmedTitle,
                notes: step.notes.trimmingCharacters(in: .whitespacesAndNewlines),
                sortOrder: index
            )
        }

        let request = UpdateMaintenanceTemplateRequest(steps: stepData)

        Task {
            do {
                _ = try await equipmentUseCases.updateMaintenanceTemplate(template, request)
                dismiss()
            } catch {
                alertCoordinator.show(error)
            }
        }
    }
}

// MARK: - Step Row

private struct MaintenanceStepRow: View {
    @Binding var step: StepItem
    var isFocused: Bool
    
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Step title", text: $step.title)
                .fontWeight(.medium)
            
            if isExpanded || !step.notes.isEmpty {
                TextField("Notes", text: $step.notes, axis: .vertical)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1...5)
            }
        }
        .onChange(of: isFocused) { _, focused in
            withAnimation {
                isExpanded = focused
            }
        }
    }
}

// MARK: - Local Step Model

struct StepItem: Identifiable {
    let id = UUID()
    var persistentID: PersistentIdentifier?
    var title: String
    var notes: String

    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A new step that was never filled in. Saving leaves it out.
    var isUnused: Bool {
        persistentID == nil && trimmedTitle.isEmpty
            && notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Leaving this step out would lose something the user entered, so it needs a title first.
    var isMissingTitle: Bool { trimmedTitle.isEmpty && !isUnused }
}


#if DEBUG

#Preview(traits: .modifier(SampleDataModifier())) {
    NavigationStack {
        MaintenanceTemplateForm(template: MaintenanceTemplate(title: "Espresso Machine", equipment: nil, steps: []))
    }
}

#Preview("With existing steps", traits: .modifier(SampleDataModifier())) {
    NavigationStack {
        MaintenanceTemplateForm(template: MaintenanceTemplate(
            title: "Espresso Machine",
            equipment: nil,
            steps: [
                MaintenanceTemplateStep(title: "Backflush with water", notes: "", sortOrder: 0),
                MaintenanceTemplateStep(title: "Backflush with cleaner", notes: "Use Cafiza", sortOrder: 1),
                MaintenanceTemplateStep(title: "Rinse group head", notes: "", sortOrder: 2),
            ]
        ))
    }
}

#endif
