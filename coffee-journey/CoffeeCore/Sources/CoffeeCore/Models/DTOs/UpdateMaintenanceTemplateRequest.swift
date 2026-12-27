//
//  UpdateMaintenanceTemplateRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 13.04.26.
//

import Foundation
import SwiftData


public struct MaintenanceStepData {
    let id: PersistentIdentifier?
    let title: String
    let notes: String
    let sortOrder: Int

    public init(id: PersistentIdentifier?, title: String, notes: String, sortOrder: Int) {
        self.id = id
        self.title = title
        self.notes = notes
        self.sortOrder = sortOrder
    }
}

public struct UpdateMaintenanceTemplateRequest {
    let steps: [MaintenanceStepData]

    public init(steps: [MaintenanceStepData]) {
        self.steps = steps
    }
}
