//
//  AppLinkHandlerTests.swift
//  coffee-journey
//

import CoffeeCore
import SwiftData
import Testing
@testable import coffee_journey


struct AppLinkHandlerTests {
    private let context: ModelContext
    private let useCases: UseCases
    private let sheetCoordinator = SheetCoordinator()
    private let tabCoordinator = TabCoordinator()

    init() {
        context = ModelContext(ContainerFactory.createInMemory())
        useCases = UseCaseFactory.makeAll(context: context)
    }

    private func follow(_ link: AppLink, isAlertOpen: Bool = false) throws {
        try AppLinkOpener(sheetCoordinator: sheetCoordinator, tabCoordinator: tabCoordinator,
                          context: context, isAlertOpen: isAlertOpen).open(link)
    }

    private func addCoffee(_ name: String) throws -> Coffee {
        try addCoffee(name, roaster: "Roaster")
    }

    private func addCoffee(_ name: String, roaster: String) throws -> Coffee {
        try useCases.coffee.create(CoffeeDraft(name: name, roaster: roaster).createRequest)
    }

    private func addEquipment(_ name: String) throws -> Equipment {
        try useCases.equipment.create(EquipmentDraft(name: name).request)
    }

    private func brew(_ coffee: Coffee) async throws {
        let recipe = Recipe(temperature: 93, grindSetting: 10, extractionTime: 30, input: 18, output: 36)
        let request = try #require(BrewDraft(recipe: recipe).request(for: coffee, rating: .thumbsUp))
        _ = try await useCases.brew.brew(request)
    }

    @Test func `the link to the next brew opens the brew form for the coffee brewed last`() async throws {
        let coffees = try ["First", "Brewed last", "Never brewed"].map(addCoffee)
        try await brew(coffees[0])
        try await brew(coffees[1])

        try follow(.nextBrew)

        guard case .brew(let coffee, let recipe) = sheetCoordinator.activeSheet else {
            Issue.record("The brew form is not open")
            return
        }
        #expect(coffee == coffees[1])
        // The form then starts with the recipe used last, as the widget does.
        #expect(recipe == nil)
    }

    @Test func `a link leaves an open sheet as it is`() async throws {
        let open = try addCoffee("In the open form")
        try await brew(addCoffee("Brewed last"))
        sheetCoordinator.present(.brew(open, nil))

        try follow(.nextBrew)

        guard case .brew(let coffee, _) = sheetCoordinator.activeSheet else {
            Issue.record("The brew form is not open")
            return
        }
        #expect(coffee == open)
    }

    @Test func `nothing opens without a coffee to brew`() throws {
        _ = try addCoffee("Never brewed")

        try follow(.nextBrew)

        #expect(sheetCoordinator.activeSheet == nil)
    }

    @Test func `the link to a coffee opens its page on the Coffee tab`() throws {
        _ = try addCoffee("Same name", roaster: "Other roaster")
        _ = try addCoffee("Other name", roaster: "Roaster")
        let coffee = try addCoffee("Same name", roaster: "Roaster")
        tabCoordinator.selectedTab = .stats

        try follow(.coffee(roaster: "Roaster", name: "Same name"))

        #expect(tabCoordinator.selectedTab == .coffee)
        #expect(tabCoordinator.coffeeRouter.selection == .coffeeDetails(coffee))
        #expect(sheetCoordinator.activeSheet == nil)
    }

    @Test func `the link to a coffee replaces the page of another one`() throws {
        let other = try addCoffee("Other")
        let coffee = try addCoffee("Coffee")
        tabCoordinator.coffeeRouter.selection = .coffeeDetails(other)
        tabCoordinator.coffeeRouter.path = [.brewHistory(other, nil)]

        try follow(.coffee(roaster: "Roaster", name: "Coffee"))

        #expect(tabCoordinator.coffeeRouter.selection == .coffeeDetails(coffee))
        #expect(tabCoordinator.coffeeRouter.path.isEmpty)
    }

    @Test func `the link to a coffee leaves an open sheet as it is`() throws {
        _ = try addCoffee("Coffee")
        sheetCoordinator.present(.addCoffee)
        tabCoordinator.selectedTab = .equipment

        try follow(.coffee(roaster: "Roaster", name: "Coffee"))

        #expect(sheetCoordinator.activeSheet?.id == "addCoffee")
        #expect(tabCoordinator.selectedTab == .equipment)
        #expect(tabCoordinator.coffeeRouter.selection == nil)
    }

    @Test func `the link to a coffee leaves an open edit screen as it is`() throws {
        let edited = try addCoffee("Being edited")
        _ = try addCoffee("Coffee")
        tabCoordinator.coffeeRouter.selection = .coffeeDetails(edited)
        tabCoordinator.coffeeRouter.path = [.editCoffee(edited)]

        try follow(.coffee(roaster: "Roaster", name: "Coffee"))

        #expect(tabCoordinator.coffeeRouter.selection == .coffeeDetails(edited))
        #expect(tabCoordinator.coffeeRouter.path == [.editCoffee(edited)])
    }

    @Test func `the link to a coffee leaves the page below an open alert as it is`() throws {
        let other = try addCoffee("Other")
        _ = try addCoffee("Coffee")
        tabCoordinator.coffeeRouter.selection = .coffeeDetails(other)

        try follow(.coffee(roaster: "Roaster", name: "Coffee"), isAlertOpen: true)

        #expect(tabCoordinator.coffeeRouter.selection == .coffeeDetails(other))
    }

    @Test func `the link to a coffee that no longer exists changes nothing`() throws {
        let other = try addCoffee("Other")
        tabCoordinator.selectedTab = .equipment
        tabCoordinator.coffeeRouter.selection = .coffeeDetails(other)
        tabCoordinator.coffeeRouter.path = [.brewHistory(other, nil)]

        try follow(.coffee(roaster: "Roaster", name: "Deleted"))

        #expect(tabCoordinator.selectedTab == .equipment)
        #expect(tabCoordinator.coffeeRouter.selection == .coffeeDetails(other))
        #expect(tabCoordinator.coffeeRouter.path == [.brewHistory(other, nil)])
    }

    @Test func `the link to equipment opens its page on the Equipment tab`() throws {
        let other = try addEquipment("Other")
        let equipment = try addEquipment("Grinder")
        tabCoordinator.equipmentRouter.selection = .equipmentDetails(other)
        tabCoordinator.equipmentRouter.path = [.maintenanceHistory(other)]

        try follow(.equipment(name: "Grinder"))

        #expect(tabCoordinator.selectedTab == .equipment)
        #expect(tabCoordinator.equipmentRouter.selection == .equipmentDetails(equipment))
        #expect(tabCoordinator.equipmentRouter.path.isEmpty)
        #expect(tabCoordinator.coffeeRouter.selection == nil)
    }

    @Test func `the link to equipment leaves an open sheet as it is`() throws {
        _ = try addEquipment("Grinder")
        sheetCoordinator.present(.addCoffee)

        try follow(.equipment(name: "Grinder"))

        #expect(sheetCoordinator.activeSheet?.id == "addCoffee")
        #expect(tabCoordinator.selectedTab == .coffee)
        #expect(tabCoordinator.equipmentRouter.selection == nil)
    }

    @Test func `the link to equipment leaves the page below an open alert as it is`() throws {
        let other = try addEquipment("Other")
        _ = try addEquipment("Grinder")
        tabCoordinator.equipmentRouter.selection = .equipmentDetails(other)

        try follow(.equipment(name: "Grinder"), isAlertOpen: true)

        #expect(tabCoordinator.equipmentRouter.selection == .equipmentDetails(other))
    }

    @Test func `the link to equipment leaves an open edit screen as it is`() throws {
        let edited = try addCoffee("Being edited")
        _ = try addEquipment("Grinder")
        tabCoordinator.coffeeRouter.selection = .coffeeDetails(edited)
        tabCoordinator.coffeeRouter.path = [.editCoffee(edited)]

        try follow(.equipment(name: "Grinder"))

        #expect(tabCoordinator.selectedTab == .coffee)
        #expect(tabCoordinator.coffeeRouter.path == [.editCoffee(edited)])
    }

    @Test func `the link to equipment that no longer exists changes nothing`() throws {
        let other = try addEquipment("Other")
        tabCoordinator.equipmentRouter.selection = .equipmentDetails(other)
        tabCoordinator.equipmentRouter.path = [.maintenanceHistory(other)]

        try follow(.equipment(name: "Deleted"))

        #expect(tabCoordinator.selectedTab == .coffee)
        #expect(tabCoordinator.equipmentRouter.selection == .equipmentDetails(other))
        #expect(tabCoordinator.equipmentRouter.path == [.maintenanceHistory(other)])
    }

    @Test func `the link to the stats opens their tab and keeps the pages of the others`() throws {
        let coffee = try addCoffee("Coffee")
        tabCoordinator.coffeeRouter.selection = .coffeeDetails(coffee)
        tabCoordinator.coffeeRouter.path = [.brewHistory(coffee, nil)]

        try follow(.stats)

        #expect(tabCoordinator.selectedTab == .stats)
        #expect(tabCoordinator.coffeeRouter.selection == .coffeeDetails(coffee))
        #expect(tabCoordinator.coffeeRouter.path == [.brewHistory(coffee, nil)])
    }

    @Test func `the link to the stats leaves an open sheet as it is`() throws {
        sheetCoordinator.present(.addCoffee)

        try follow(.stats)

        #expect(sheetCoordinator.activeSheet?.id == "addCoffee")
        #expect(tabCoordinator.selectedTab == .coffee)
    }

    @Test func `the link to the stats leaves the page below an open alert as it is`() throws {
        try follow(.stats, isAlertOpen: true)

        #expect(tabCoordinator.selectedTab == .coffee)
    }

    @Test func `the link to the stats leaves an open edit screen as it is`() throws {
        let edited = try addCoffee("Being edited")
        tabCoordinator.coffeeRouter.selection = .coffeeDetails(edited)
        tabCoordinator.coffeeRouter.path = [.editCoffee(edited)]

        try follow(.stats)

        #expect(tabCoordinator.selectedTab == .coffee)
        #expect(tabCoordinator.coffeeRouter.path == [.editCoffee(edited)])
    }
}
