//
//  EquipmentUseCases.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.02.26.
//

import Foundation
import SwiftData


public struct EquipmentUseCases {
    public var create: @MainActor (CreateEquipmentRequest) throws -> Equipment
    public var update: @MainActor (Equipment, UpdateEquipmentRequest) throws -> Equipment
    public var delete: @MainActor (Equipment) throws -> Void
    public var performMaintenance: @MainActor (Equipment, [String], [String]) async throws -> Equipment
    public var updateMaintenanceTemplate: @MainActor (Equipment, UpdateMaintenanceTemplateRequest) async throws -> Void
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
