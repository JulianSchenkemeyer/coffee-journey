//
//  EquipmentUseCases.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//

import Foundation
import SwiftUI
import SwiftData


struct EquipmentUseCases {
    var create: @MainActor (CreateEquipmentRequest) throws -> Equipment
    var update: @MainActor (Equipment, UpdateEquipmentRequest) throws -> Equipment
    var delete: @MainActor (Equipment) throws -> Void
    var performMaintenance: @MainActor (Equipment, [String], [String]) async throws -> Equipment
    var updateMaintenanceTemplate: @MainActor (Equipment, UpdateMaintenanceTemplateRequest) async throws -> Void
}

enum EquipmentUseCaseFactory {
    
    @MainActor
    static func make(
        repository: any EquipmentRepository,
        transaction: any PersistenceTransaction
    ) -> EquipmentUseCases {
        let create = CreateEquipment(repository: repository).callAsFunction
        let update = UpdateEquipment(repository: repository).callAsFunction
        let delete = DeleteEquipment(repository: repository).callAsFunction
        let performMaintenance = PerformMaintenance(repository: repository, transaction: transaction).callAsFunction
        let updateMaintenanceTemplate = UpdateMaintenanceTemplate(repository: repository, transaction: transaction).callAsFunction

        return EquipmentUseCases(
            create: create,
            update: update,
            delete: delete,
            performMaintenance: performMaintenance,
            updateMaintenanceTemplate: updateMaintenanceTemplate
        )
    }
}

extension EnvironmentValues {
    @Entry var equipmentUseCases: EquipmentUseCases = {
        return EquipmentUseCases(
            create: { _ in
                fatalError("EquipmentUseCases not injected")
            },
            update: { _, _ in
                fatalError("EquipmentUseCases not injected")
            },
            delete: { _ in
                fatalError("EquipmentUseCases not injected")
            },
            performMaintenance: { _, _, _ in
                fatalError("EquipmentUseCases not injected")
            },
            updateMaintenanceTemplate: { _, _ in
                fatalError("EquipmentUseCases not injected")
            }
        )
    }()
}
