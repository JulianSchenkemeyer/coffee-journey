//
//  UpdateMaintenanceTemplate.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 13.04.26.
//

import Foundation
import SwiftData


/// Saves the maintenance steps of a piece of equipment. The template is created with its first
/// steps, so opening the checklist and closing it again stores nothing.
struct UpdateMaintenanceTemplate {
    let repository: EquipmentRepository
    let transaction: any PersistenceTransaction

    func callAsFunction(equipment: Equipment, request: UpdateMaintenanceTemplateRequest) async throws {
        if equipment.maintenanceTemplate == nil && request.steps.isEmpty { return }
        // Checked before anything is changed, so one invalid step rejects the whole request.
        let steps = try EquipmentRules.validSteps(request.steps)

        try await transaction.perform {
            let template = equipment.maintenanceTemplate ?? addTemplate(to: equipment)
            let existingByID = Dictionary(
                uniqueKeysWithValues: template.steps.map { ($0.id, $0) }
            )
            let requestedIDs = Set(steps.compactMap(\.id))

            let toDelete = template.steps.filter { !requestedIDs.contains($0.id) }
            for step in toDelete {
                repository.remove(step)
            }

            for data in steps {
                if let id = data.id, let existing = existingByID[id] {
                    existing.title = data.title
                    existing.notes = data.notes
                    existing.sortOrder = data.sortOrder
                } else {
                    let step = MaintenanceTemplateStep(
                        title: data.title,
                        notes: data.notes,
                        sortOrder: data.sortOrder
                    )
                    repository.insert(step)
                    template.steps.append(step)
                }
            }
        }
    }

    private func addTemplate(to equipment: Equipment) -> MaintenanceTemplate {
        let template = MaintenanceTemplate(title: equipment.name, equipment: equipment, steps: [])
        equipment.maintenanceTemplate = template
        return template
    }
}
