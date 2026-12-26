//
//  StepItemTests.swift
//  coffee-journey
//

import CoffeeCore
import Foundation
import Testing
import SwiftData
@testable import coffee_journey


struct StepItemTests {
    private func storedStepID() throws -> PersistentIdentifier {
        let step = MaintenanceTemplateStep(title: "Backflush", notes: "", sortOrder: 0)
        return step.persistentModelID
    }

    @Test func anExistingStepNeedsATitle() throws {
        let step = StepItem(persistentID: try storedStepID(), title: "  ", notes: "")

        #expect(step.isMissingTitle)
        #expect(!step.isUnused)
    }

    @Test func aBlankNewStepIsLeftOut() {
        let step = StepItem(title: " ", notes: "\n")

        #expect(step.isUnused)
        #expect(!step.isMissingTitle)
    }

    @Test func aNewStepWithNotesNeedsATitle() {
        #expect(StepItem(title: "", notes: "Use Cafiza").isMissingTitle)
    }

    @Test func aTitledStepIsComplete() {
        let step = StepItem(title: " Descale ", notes: "")

        #expect(!step.isMissingTitle)
        #expect(!step.isUnused)
        #expect(step.trimmedTitle == "Descale")
    }
}
