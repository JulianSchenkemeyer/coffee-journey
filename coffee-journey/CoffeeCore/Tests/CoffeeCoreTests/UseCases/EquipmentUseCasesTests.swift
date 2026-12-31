//
//  EquipmentUseCasesTests.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 11.03.26.
//
import Foundation
import Testing
import SwiftData
@testable import CoffeeCore


struct EquipmentUseCasesTests {

    // MARK: - Helpers

    private func prepareEnvironment() throws -> (SwiftDataEquipmentRepository, SwiftDataPersistenceTransaction, ModelContext) {
        let container = ContainerFactory.createInMemory()
        let context = ModelContext(container)
        let persistenceContext = SwiftDataPersistenceContext(modelContext: context)
        let transaction = SwiftDataPersistenceTransaction(persistenceContext: persistenceContext)
        let repository = SwiftDataEquipmentRepository(persistenceContext: persistenceContext)
        return (repository, transaction, context)
    }

    private func makeEquipment(into context: ModelContext) -> Equipment {
        let equipment = Equipment(
            name: "Niche Zero",
            brand: "Niche",
            type: EquipmentType.grinder.rawValue,
            notes: ""
        )
        context.insert(equipment)
        return equipment
    }

    private func makeCreateRequest() -> EquipmentRequest {
        EquipmentRequest(
            name: "Picopresso",
            brand: "Wacaco",
            type: .machine,
            notes: "Travel-sized"
        )
    }

    // MARK: - CreateEquipment

    @Test func createEquipmentPersistsEquipment() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = CreateEquipment(repository: repository)

        try useCase(request: makeCreateRequest())

        let all = try context.fetch(FetchDescriptor<Equipment>())
        #expect(all.count == 1)
    }

    @Test func createEquipmentMapsRequestFields() throws {
        let (repository, _, _) = try prepareEnvironment()
        let useCase = CreateEquipment(repository: repository)

        let created = try useCase(request: makeCreateRequest())

        #expect(created.name == "Picopresso")
        #expect(created.brand == "Wacaco")
        #expect(created.type == .machine)
        #expect(created.notes == "Travel-sized")
    }

    @Test func createEquipmentReturnsCreatedEquipment() throws {
        let (repository, _, _) = try prepareEnvironment()
        let useCase = CreateEquipment(repository: repository)

        let created = try useCase(request: makeCreateRequest())

        #expect(created.name == "Picopresso")
    }

    // MARK: - UpdateEquipment

    @Test func updateEquipmentAppliesRequestFields() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = UpdateEquipment(repository: repository)
        let equipment = makeEquipment(into: context)
        let request = EquipmentRequest(
            name: "Niche Duo",
            brand: "Niche Coffee",
            type: .grinder,
            notes: "Upgraded model"
        )

        try useCase(equipment: equipment, request: request)

        #expect(equipment.name == "Niche Duo")
        #expect(equipment.brand == "Niche Coffee")
        #expect(equipment.type == .grinder)
        #expect(equipment.notes == "Upgraded model")
    }

    @Test func updateEquipmentReturnsSameEquipment() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = UpdateEquipment(repository: repository)
        let equipment = makeEquipment(into: context)
        let request = EquipmentRequest(
            name: "Updated",
            brand: "Updated",
            type: .kettle,
            notes: ""
        )

        let result = try useCase(equipment: equipment, request: request)

        #expect(result.persistentModelID == equipment.persistentModelID)
    }

    // MARK: - Grinder options

    @Test func createEquipmentPersistsGrinderOptions() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = CreateEquipment(repository: repository)
        let request = EquipmentRequest(
            name: "C40",
            brand: "Comandante",
            type: .grinder,
            notes: "",
            grinderOptions: GrinderOptions(isStepless: true, startingPoint: 7.5)
        )

        try useCase(request: request)

        // Fresh context so the options come back from the store, not the in-memory object.
        let fetched = try ModelContext(context.container).fetch(FetchDescriptor<Equipment>())
        let options = try #require(fetched.first?.grinderOptions)
        #expect(options.isStepless)
        #expect(options.startingPoint == 7.5)
    }

    @Test func equipmentWithoutGrinderOptionsFallsBackToDefaults() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = CreateEquipment(repository: repository)

        try useCase(request: makeCreateRequest())

        let fetched = try #require(try ModelContext(context.container).fetch(FetchDescriptor<Equipment>()).first)
        #expect(fetched.grinderOptions == nil)
        #expect(fetched.isStepless == false)
        #expect(fetched.grindStep == RecipeConstants.GrindSetting.steppedStep)
        #expect(fetched.startingGrindSetting == RecipeConstants.GrindSetting.defaultValue)
    }

    @Test func updateEquipmentReplacesGrinderOptions() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = UpdateEquipment(repository: repository)
        let equipment = makeEquipment(into: context)
        equipment.grinderOptions = GrinderOptions(isStepless: true, startingPoint: 7.5)
        let request = EquipmentRequest(
            name: equipment.name,
            brand: equipment.brand,
            type: .grinder,
            notes: "",
            grinderOptions: GrinderOptions(isStepless: false, startingPoint: 15)
        )

        try useCase(equipment: equipment, request: request)

        #expect(equipment.isStepless == false)
        #expect(equipment.grindStep == RecipeConstants.GrindSetting.steppedStep)
        #expect(equipment.startingGrindSetting == 15)
    }

    @Test func updateEquipmentCanClearGrinderOptions() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = UpdateEquipment(repository: repository)
        let equipment = makeEquipment(into: context)
        equipment.grinderOptions = GrinderOptions(isStepless: true, startingPoint: 7.5)
        let request = EquipmentRequest(
            name: equipment.name,
            brand: equipment.brand,
            type: .machine,
            notes: "",
            grinderOptions: nil
        )

        try useCase(equipment: equipment, request: request)

        let fetched = try #require(try ModelContext(context.container).fetch(FetchDescriptor<Equipment>()).first)
        #expect(fetched.grinderOptions == nil)
    }

    // MARK: - Equipment rules

    @Test func createEquipmentRejectsABlankName() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = CreateEquipment(repository: repository)

        for name in ["", " \n"] {
            let thrown = #expect(throws: EquipmentError.self) {
                try useCase(request: EquipmentRequest(name: name, brand: "Fellow", type: .kettle, notes: ""))
            }
            #expect(thrown == .missingName)
        }
        #expect(!context.hasChanges)
        #expect(try ModelContext(context.container).fetchCount(FetchDescriptor<Equipment>()) == 0)
    }

    @Test func updateEquipmentRejectsABlankNameAndChangesNothing() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = UpdateEquipment(repository: repository)
        let equipment = makeEquipment(into: context)
        equipment.grinderOptions = GrinderOptions(isStepless: true, startingPoint: 7.5)
        try context.save()

        for name in ["", " \n"] {
            let thrown = #expect(throws: EquipmentError.self) {
                try useCase(equipment: equipment, request: EquipmentRequest(
                    name: name, brand: "Changed", type: .kettle, notes: "Changed"
                ))
            }
            #expect(thrown == .missingName)
        }
        #expect(!context.hasChanges)

        // Fresh context so the second result comes from the store, not from the in-memory object.
        let stored = try #require(try ModelContext(context.container).fetch(FetchDescriptor<Equipment>()).first)
        for unchanged in [equipment, stored] {
            #expect(unchanged.name == "Niche Zero")
            #expect(unchanged.brand == "Niche")
            #expect(unchanged.type == .grinder)
            #expect(unchanged.notes == "")
            #expect(unchanged.grinderOptions?.startingPoint == 7.5)
        }
    }

    @Test func equipmentTextsAreStoredWithoutSurroundingSpaces() throws {
        let (repository, _, _) = try prepareEnvironment()

        let equipment = try CreateEquipment(repository: repository)(request: EquipmentRequest(
            name: " Stagg EKG ", brand: "Fellow\n", type: .kettle, notes: " Matte black\n"
        ))
        #expect(equipment.name == "Stagg EKG")
        #expect(equipment.brand == "Fellow")
        #expect(equipment.notes == "Matte black")

        // Only the name is required.
        try UpdateEquipment(repository: repository)(equipment: equipment, request: EquipmentRequest(
            name: "\nStagg ", brand: " ", type: .kettle, notes: "\nWhite "
        ))
        #expect(equipment.name == "Stagg")
        #expect(equipment.brand == "")
        #expect(equipment.notes == "White")
    }

    @Test func onlyGrindersKeepGrinderOptions() throws {
        let (repository, _, context) = try prepareEnvironment()
        let options = GrinderOptions(isStepless: true, startingPoint: 7.5)

        for type in EquipmentType.allCases where type != .grinder {
            let created = try CreateEquipment(repository: repository)(request: EquipmentRequest(
                name: "Created", brand: "", type: type, notes: "", grinderOptions: options
            ))
            #expect(created.grinderOptions == nil)

            let retyped = makeEquipment(into: context)
            retyped.grinderOptions = options
            try UpdateEquipment(repository: repository)(equipment: retyped, request: EquipmentRequest(
                name: "Retyped", brand: "", type: type, notes: "", grinderOptions: options
            ))
            #expect(retyped.type == type)
            #expect(retyped.grinderOptions == nil)
        }
    }

    @Test func startingPointsAreStoredWithOneDecimal() throws {
        let (repository, _, _) = try prepareEnvironment()
        // What the stepper makes of 12.3 and 7.3.
        let request = { (startingPoint: Double) in
            EquipmentRequest(name: "C40", brand: "", type: .grinder, notes: "",
                             grinderOptions: GrinderOptions(isStepless: true, startingPoint: startingPoint))
        }

        let grinder = try CreateEquipment(repository: repository)(request: request(12.299999999999999))
        #expect(grinder.grinderOptions?.startingPoint == 12.3)
        #expect(grinder.grinderOptions?.isStepless == true)

        try UpdateEquipment(repository: repository)(equipment: grinder, request: request(7.299999999999999))
        #expect(grinder.grinderOptions?.startingPoint == 7.3)
    }

    // MARK: - DeleteEquipment

    @Test func deleteEquipmentRemovesFromStore() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = DeleteEquipment(repository: repository)
        let equipment = makeEquipment(into: context)
        try context.save()

        try useCase(equipment: equipment)

        let remaining = try context.fetch(FetchDescriptor<Equipment>())
        #expect(remaining.isEmpty)
    }
    
    @Test func `deleting equipment deletes its template but keeps recipes and maintenance history`() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = DeleteEquipment(repository: repository)
        let grinder = makeEquipment(into: context)
        let brewer = Equipment(name: "Robot", brand: "Cafelat", type: EquipmentType.machine.rawValue, notes: "")
        let recipe = Recipe(
            minTemperature: 90, maxTemperature: 94, minGrindSetting: 9, maxGrindSetting: 10,
            minExtractionTime: 28, maxExtractionTime: 32, minBeans: 18, maxBeans: 18,
            minOutput: 36, maxOutput: 36, brewer: brewer, grinder: grinder
        )
        context.insert(recipe)
        let template = MaintenanceTemplate(
            title: "Cleaning",
            equipment: grinder,
            steps: [MaintenanceTemplateStep(title: "Brush burrs", notes: "", sortOrder: 0)]
        )
        grinder.maintenanceTemplate = template
        context.insert(MaintenanceInstance(
            template: template, completedAt: .now, completedSteps: ["Brush burrs"], uncompletedSteps: []
        ))
        try context.save()

        try useCase(equipment: grinder)

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let stored = ModelContext(context.container)
        #expect(try stored.fetchCount(FetchDescriptor<MaintenanceTemplate>()) == 0)
        #expect(try stored.fetchCount(FetchDescriptor<MaintenanceTemplateStep>()) == 0)

        let recipes = try stored.fetch(FetchDescriptor<Recipe>())
        #expect(recipes.count == 1)
        #expect(recipes.first?.grinder == nil)
        #expect(recipes.first?.brewer?.name == "Robot")

        let instances = try stored.fetch(FetchDescriptor<MaintenanceInstance>())
        #expect(instances.count == 1)
        #expect(instances.first?.template == nil)
        #expect(instances.first?.completedSteps == ["Brush burrs"])
    }

    // MARK: - UpdateMaintenanceTemplate

    @Test func `updating a maintenance template reorders, keeps, adds and deletes steps`() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = UpdateMaintenanceTemplate(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)
        let first = MaintenanceTemplateStep(title: "First", notes: "", sortOrder: 0)
        let removed = MaintenanceTemplateStep(title: "Removed", notes: "", sortOrder: 1)
        let last = MaintenanceTemplateStep(title: "Last", notes: "", sortOrder: 2)
        let template = MaintenanceTemplate(title: "Cleaning", equipment: equipment, steps: [first, removed, last])
        equipment.maintenanceTemplate = template
        try context.save()

        try await useCase(equipment: equipment, request: UpdateMaintenanceTemplateRequest(steps: [
            MaintenanceStepData(id: last.id, title: "Last, now first", notes: "Changed", sortOrder: 0),
            MaintenanceStepData(id: nil, title: "New", notes: "", sortOrder: 1),
            MaintenanceStepData(id: first.id, title: "First", notes: "", sortOrder: 2),
        ]))

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let steps = try ModelContext(context.container).fetch(
            FetchDescriptor<MaintenanceTemplateStep>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(steps.map(\.title) == ["Last, now first", "New", "First"])
        #expect(steps.map(\.notes) == ["Changed", "", ""])
        #expect(steps.allSatisfy { $0.template?.title == "Cleaning" })
        // Kept steps are changed in place instead of being replaced.
        #expect(steps.first?.persistentModelID == last.persistentModelID)
        #expect(steps.last?.persistentModelID == first.persistentModelID)
    }

    @Test func theFirstStepsCreateTheMaintenanceTemplate() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = UpdateMaintenanceTemplate(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)
        try context.save()

        // Saving an empty checklist stores nothing.
        try await useCase(equipment: equipment, request: UpdateMaintenanceTemplateRequest(steps: []))
        #expect(equipment.maintenanceTemplate == nil)

        try await useCase(equipment: equipment, request: UpdateMaintenanceTemplateRequest(steps: [
            MaintenanceStepData(id: nil, title: "Descale", notes: "", sortOrder: 0)
        ]))

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let templates = try ModelContext(context.container).fetch(FetchDescriptor<MaintenanceTemplate>())
        #expect(templates.map(\.title) == ["Niche Zero"])
        #expect(templates.first?.equipment?.name == "Niche Zero")
        #expect(templates.first?.steps.map(\.title) == ["Descale"])
    }

    @Test func `a maintenance step without a title is rejected and nothing changes`() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = UpdateMaintenanceTemplate(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)
        let kept = MaintenanceTemplateStep(title: "Backflush", notes: "Daily", sortOrder: 0)
        let removed = MaintenanceTemplateStep(title: "Descale", notes: "", sortOrder: 1)
        equipment.maintenanceTemplate = MaintenanceTemplate(title: "Cleaning", equipment: equipment, steps: [kept, removed])
        try context.save()

        // The valid changes before the blank step must not be saved either.
        let thrown = await #expect(throws: EquipmentError.self) {
            try await useCase(equipment: equipment, request: UpdateMaintenanceTemplateRequest(steps: [
                MaintenanceStepData(id: kept.id, title: "Changed", notes: "Changed", sortOrder: 1),
                MaintenanceStepData(id: nil, title: "New", notes: "", sortOrder: 0),
                MaintenanceStepData(id: nil, title: " \n", notes: "Use Cafiza", sortOrder: 2),
            ]))
        }
        #expect(thrown == .missingStepTitle)
        #expect(!context.hasChanges)
        #expect(kept.title == "Backflush")

        // Fresh context so the result comes from the store, not from the in-memory objects.
        let steps = try ModelContext(context.container).fetch(
            FetchDescriptor<MaintenanceTemplateStep>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(steps.map(\.title) == ["Backflush", "Descale"])
        #expect(steps.map(\.notes) == ["Daily", ""])
    }

    @Test func aRejectedFirstStepCreatesNoMaintenanceTemplate() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = UpdateMaintenanceTemplate(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)
        try context.save()

        let thrown = await #expect(throws: EquipmentError.self) {
            try await useCase(equipment: equipment, request: UpdateMaintenanceTemplateRequest(steps: [
                MaintenanceStepData(id: nil, title: "", notes: "", sortOrder: 0)
            ]))
        }
        #expect(thrown == .missingStepTitle)
        #expect(equipment.maintenanceTemplate == nil)

        let stored = ModelContext(context.container)
        #expect(try stored.fetchCount(FetchDescriptor<MaintenanceTemplate>()) == 0)
        #expect(try stored.fetchCount(FetchDescriptor<MaintenanceTemplateStep>()) == 0)
    }

    @Test func maintenanceStepsAreStoredWithoutSurroundingSpaces() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = UpdateMaintenanceTemplate(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)
        let existing = MaintenanceTemplateStep(title: "Backflush", notes: "", sortOrder: 0)
        equipment.maintenanceTemplate = MaintenanceTemplate(title: "Cleaning", equipment: equipment, steps: [existing])
        try context.save()

        try await useCase(equipment: equipment, request: UpdateMaintenanceTemplateRequest(steps: [
            MaintenanceStepData(id: existing.id, title: " Backflush\n", notes: " Daily ", sortOrder: 0),
            MaintenanceStepData(id: nil, title: " Descale ", notes: "\nMonthly", sortOrder: 1),
        ]))

        let steps = try ModelContext(context.container).fetch(
            FetchDescriptor<MaintenanceTemplateStep>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(steps.map(\.title) == ["Backflush", "Descale"])
        #expect(steps.map(\.notes) == ["Daily", "Monthly"])
    }

    // MARK: - PerformMaintenance
    
    @Test func performMaintenanceIncrementsMaintenanceCounter() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = PerformMaintenance(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)

        equipment.totalUses = 3
        equipment.usesSinceLastMaintenance = 3
        _ = try context.save()

        try await useCase(equipment: equipment, completedSteps: [], uncompletedSteps: [])

        #expect(equipment.maintenanceCounter == 1)

        try await useCase(equipment: equipment, completedSteps: [], uncompletedSteps: [])

        #expect(equipment.maintenanceCounter == 2)
    }

    @Test func performMaintenanceDoesNotChangeTotalUses() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = PerformMaintenance(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)

        equipment.totalUses = 3
        equipment.usesSinceLastMaintenance = 3
        _ = try context.save()

        try await useCase(equipment: equipment, completedSteps: [], uncompletedSteps: [])

        #expect(equipment.totalUses == 3)
    }

    @Test func performMaintenanceResets() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = PerformMaintenance(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)

        equipment.totalUses = 3
        equipment.usesSinceLastMaintenance = 3
        _ = try context.save()

        try await useCase(equipment: equipment, completedSteps: [], uncompletedSteps: [])

        #expect(equipment.usesSinceLastMaintenance == 0)
    }

    // MARK: - PerformMaintenance atomicity

    private struct MaintenanceTestError: Error {}

    @Test func `performed maintenance is rolled back when the outer transaction throws`() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = PerformMaintenance(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)
        let template = MaintenanceTemplate(title: "Test", equipment: equipment, steps: [])
        equipment.maintenanceTemplate = template
        try context.save()

        await #expect(throws: MaintenanceTestError.self) {
            try await transaction.perform {
                _ = try await useCase(equipment: equipment, completedSteps: ["step"], uncompletedSteps: [])
                throw MaintenanceTestError()
            }
        }

        // Persisted state is what matters for atomicity. SwiftData's rollback reverts the
        // store, but in-memory model property mutations may linger on the local reference —
        // that's a SwiftData quirk, not an atomicity bug. The committed store is correct.
        let instances = try context.fetch(FetchDescriptor<MaintenanceInstance>())
        #expect(instances.isEmpty, "staged MaintenanceInstance must be rolled back when the outer transaction throws")
    }

    // MARK: - UpdateMaintenanceTemplate atomicity

    @Test func `template steps are rolled back when the outer transaction throws`() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = UpdateMaintenanceTemplate(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)
        let template = MaintenanceTemplate(title: "Test", equipment: equipment, steps: [])
        equipment.maintenanceTemplate = template
        try context.save()

        let request = UpdateMaintenanceTemplateRequest(steps: [
            MaintenanceStepData(id: nil, title: "Descale", notes: "", sortOrder: 0)
        ])

        await #expect(throws: MaintenanceTestError.self) {
            try await transaction.perform {
                try await useCase(equipment: equipment, request: request)
                throw MaintenanceTestError()
            }
        }

        let steps = try context.fetch(FetchDescriptor<MaintenanceTemplateStep>())
        #expect(steps.isEmpty, "staged MaintenanceTemplateStep must be rolled back when the outer transaction throws")
    }

    @Test func performMaintenanceUpdatesLastMaintenanceDate() async throws {
        let (repository, transaction, context) = try prepareEnvironment()
        let useCase = PerformMaintenance(repository: repository, transaction: transaction)
        let equipment = makeEquipment(into: context)

        equipment.totalUses = 3
        equipment.usesSinceLastMaintenance = 3
        _ = try context.save()

        let before = Date.now
        try await useCase(equipment: equipment, completedSteps: [], uncompletedSteps: [])
        let after = Date.now

        let lastMaintenance = try #require(equipment.lastMaintenance)
        #expect(lastMaintenance >= before)
        #expect(lastMaintenance <= after)
    }

    // MARK: - Type of used equipment

    private func makeUpdateRequest(type: EquipmentType) -> EquipmentRequest {
        EquipmentRequest(name: "Renamed", brand: "Niche", type: type, notes: "")
    }

    private func addRecipe(brewer: Equipment? = nil, grinder: Equipment? = nil, into context: ModelContext) throws {
        context.insert(Recipe(temperature: 94, grindSetting: 10, extractionTime: 30, input: 18, output: 36,
                              brewer: brewer, grinder: grinder))
        try context.save()
    }

    @Test func updateEquipmentRejectsANewTypeWhileRecipesUseIt() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = UpdateEquipment(repository: repository)
        let grinder = makeEquipment(into: context)
        try addRecipe(grinder: grinder, into: context)

        #expect(throws: EquipmentError.self) {
            try useCase(equipment: grinder, request: makeUpdateRequest(type: .kettle))
        }
        #expect(grinder.type == .grinder)
        #expect(grinder.name == "Niche Zero")

        try useCase(equipment: grinder, request: makeUpdateRequest(type: .grinder))
        #expect(grinder.name == "Renamed")
    }

    @Test func `equipment with the wrong type can get the one its recipes need`() throws {
        let (repository, _, context) = try prepareEnvironment()
        let useCase = UpdateEquipment(repository: repository)
        let kettle = makeEquipment(into: context)
        kettle.typeDescription = EquipmentType.kettle.rawValue
        try addRecipe(grinder: kettle, into: context)

        #expect(kettle.selectableTypes == [.grinder, .kettle])

        try useCase(equipment: kettle, request: makeUpdateRequest(type: .grinder))

        #expect(kettle.type == .grinder)
        #expect(kettle.selectableTypes == [.grinder])
    }

    @Test func equipmentWithoutRecipesCanGetAnyType() throws {
        let (_, _, context) = try prepareEnvironment()

        #expect(makeEquipment(into: context).selectableTypes == EquipmentType.allCases)
    }

    // MARK: - Starting point

    @Test func aSteppedGrinderSuggestsAWholeStartingPoint() throws {
        let (_, _, context) = try prepareEnvironment()
        let grinder = makeEquipment(into: context)

        grinder.grinderOptions = GrinderOptions(isStepless: false, startingPoint: 12.5)
        #expect(grinder.startingGrindSetting == 13)

        grinder.grinderOptions = GrinderOptions(isStepless: true, startingPoint: 12.5)
        #expect(grinder.startingGrindSetting == 12.5)
    }
}
