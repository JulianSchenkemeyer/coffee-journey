//
//  MachineCareTests.swift
//  coffee-journey
//

import Foundation
import SwiftData
import Testing
@testable import CoffeeCore


struct MachineCareTests {

    private let context = ModelContext(ContainerFactory.createInMemory())
    private let calendar: Calendar

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        self.calendar = calendar
    }

    private func date(month: Int = 5, day: Int, hour: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour)))
    }

    @discardableResult
    private func insert(_ name: String, brand: String = "Brand", _ type: EquipmentType, totalUses: Int = 0) -> Equipment {
        let equipment = Equipment(name: name, brand: brand, type: type.rawValue, notes: "")
        equipment.totalUses = totalUses
        context.insert(equipment)
        return equipment
    }

    private func item(_ type: EquipmentType, _ name: String = "Equipment", brand: String = "", uses: Int? = nil,
                      totalUses: Int? = nil, lastMaintenance: Date? = nil) -> MachineCare.Item {
        MachineCare.Item(name: name, brand: brand, type: type, usesSinceMaintenance: uses, totalUses: totalUses,
                         lastMaintenance: lastMaintenance)
    }

    private func machineCare() throws -> MachineCare {
        try context.save()
        return try MachineCare(in: context)
    }

    @Test(arguments: [EquipmentType.machine, .grinder])
    func `a machine and a grinder have the values of their page`(type: EquipmentType) throws {
        let equipment = insert("Equipment", type, totalUses: 120)
        equipment.usesSinceLastMaintenance = 42
        equipment.lastMaintenance = try date(day: 4, hour: 9)

        let item = try #require(try machineCare().items.first)

        #expect(item.name == "Equipment")
        #expect(item.brand == "Brand")
        #expect(item.type == type)
        #expect(item.totalUses == 120)
        #expect(item.usesSinceMaintenance == EquipmentStatistics(equipment: equipment).maintenance.sinceLast)
        #expect(item.usesSinceMaintenance == 42)
        #expect(item.lastMaintenance == equipment.lastMaintenance)
    }

    // The first schema had no counters, and equipment from then has none until its next brew.
    @Test func `a missing counter of a grinder counts as 0`() throws {
        let equipment = insert("Equipment", .grinder)
        equipment.totalUses = nil
        equipment.usesSinceLastMaintenance = nil

        let item = try #require(try machineCare().items.first)

        #expect(item.totalUses == 0)
        #expect(item.usesSinceMaintenance == 0)
    }

    @Test(arguments: [EquipmentType.kettle, .milkFrother])
    func `other equipment has days but no uses`(type: EquipmentType) throws {
        let equipment = insert("Equipment", type)
        equipment.lastMaintenance = try date(day: 4, hour: 9)
        let now = try date(day: 10, hour: 8)

        let item = try #require(try machineCare().items.first)

        #expect(item.usesSinceMaintenance == nil)
        #expect(item.totalUses == nil)
        #expect(item.daysSinceMaintenance(on: now, calendar: calendar) == 6)
        #expect(EquipmentStatistics(equipment: equipment, now: now, calendar: calendar).maintenance.sinceLast == 6)
    }

    @Test func `equipment that was never maintained has no days`() throws {
        insert("Equipment", .kettle)

        let item = try #require(try machineCare().items.first)

        #expect(item.lastMaintenance == nil)
        #expect(item.daysSinceMaintenance(on: .now) == nil)
    }

    @Test func `the days since a maintenance change at midnight and are never negative`() throws {
        let item = item(.kettle, lastMaintenance: try date(day: 4, hour: 22))

        #expect(item.daysSinceMaintenance(on: try date(day: 4, hour: 23), calendar: calendar) == 0)
        #expect(item.daysSinceMaintenance(on: try date(day: 5, hour: 0), calendar: calendar) == 1)
        #expect(item.daysSinceMaintenance(on: try date(day: 3, hour: 12), calendar: calendar) == 0)
    }

    @Test func `counted equipment shows its uses since the maintenance or its total uses`() throws {
        let item = item(.grinder, uses: 42, totalUses: 318, lastMaintenance: try date(day: 4, hour: 9))

        #expect(item.count(prefersTotal: false, on: .now) == .usesSinceMaintenance(42))
        #expect(item.count(prefersTotal: true, on: .now) == .totalUses(318))
    }

    @Test func `counted equipment that was never maintained shows its uses so far`() {
        // Equal in the app, but different here, so that a mix-up is noticed.
        let item = item(.grinder, uses: 12, totalUses: 13)

        #expect(item.count(prefersTotal: false, on: .now) == .usesSoFar(12))
        #expect(item.count(prefersTotal: true, on: .now) == .totalUses(13))
    }

    @Test(arguments: [false, true])
    func `equipment without a count shows its days with either choice`(prefersTotal: Bool) throws {
        let now = try date(day: 10, hour: 8)

        #expect(item(.kettle, lastMaintenance: try date(day: 4, hour: 9))
            .count(prefersTotal: prefersTotal, on: now, calendar: calendar) == .daysSinceMaintenance(6))
        #expect(item(.kettle).count(prefersTotal: prefersTotal, on: now, calendar: calendar) == nil)
    }

    @Test func `the last maintenance needs its year from the same day a year later`() throws {
        let item = item(.kettle, lastMaintenance: try date(day: 4, hour: 22))
        let yearLater = try #require(calendar.date(byAdding: .year, value: 1, to: try date(day: 4, hour: 0)))

        #expect(!item.lastMaintenanceNeedsYear(on: yearLater.addingTimeInterval(-1), calendar: calendar))
        #expect(item.lastMaintenanceNeedsYear(on: yearLater, calendar: calendar))
    }

    // Without the store, which could return the equipment in the right order by chance.
    @Test func `the equipment is sorted by type, name and brand`() {
        let sorted = [item(.machine, "Z"), item(.grinder, "A", brand: "Third"), item(.grinder, "B", brand: "First"),
                      item(.grinder, "B", brand: "Second"), item(.kettle, "A"), item(.milkFrother, "A")]

        #expect(MachineCare(items: sorted.reversed()).items == sorted)
    }

    @Test func `equipment is found by its name until it is renamed`() throws {
        insert("Other", .grinder)
        let equipment = insert("Old name", .grinder)
        #expect(try machineCare().item(named: "Old name")?.name == "Old name")

        equipment.name = "New name"

        #expect(try machineCare().item(named: "Old name") == nil)
    }

    @Test func `of equipment with the same name, only the one that can be found is a choice`() {
        let machineCare = MachineCare(items: [item(.grinder, "Same", brand: "B"), item(.grinder, "Same", brand: "A"),
                                              item(.grinder, "Other", brand: "C")])

        #expect(machineCare.choices.map(\.brand) == ["C", "A"])
        #expect(machineCare.choices.map { machineCare.item(named: $0.name) } == machineCare.choices)
    }

    @Test func `the same equipment is found for the widget and its link if several have the name`() throws {
        for (brand, type) in [("C", EquipmentType.grinder), ("B", .grinder), ("A", .kettle), ("D", .grinder)] {
            insert("Same", brand: brand, type)
        }
        insert("Other", brand: "A", .machine)

        #expect(try machineCare().item(named: "Same")?.brand == "B")
        #expect(try MachineCare.equipment(named: "Same", in: context)?.brand == "B")
        #expect(try MachineCare.equipment(named: "Deleted", in: context) == nil)
    }

    @Test func `a widget shows the suggestion until something is chosen`() {
        let machineCare = MachineCare(items: [item(.grinder, "Used", totalUses: 300), item(.grinder, "Unused", totalUses: 0)])

        #expect(machineCare.selection(named: nil) == .equipment(item(.grinder, "Used", totalUses: 300)))
        #expect(machineCare.selection(named: "Unused") == .equipment(item(.grinder, "Unused", totalUses: 0)))
    }

    @Test func `a widget doesn't switch to other equipment when the chosen one is gone`() {
        #expect(MachineCare(items: [item(.grinder, "Other")]).selection(named: "Deleted") == .notFound)
    }

    @Test(arguments: [nil, "Deleted"])
    func `without equipment there is nothing to choose again`(name: String?) {
        #expect(MachineCare(items: []).selection(named: name) == .noEquipment)
    }

    @Test func `every stored choice has a result, also if its equipment is gone`() {
        let choices = MachineCare.storedChoices(named: ["Deleted", "C40"], in: MachineCare(items: [item(.grinder, "C40")]))

        #expect(choices.map(\.name) == ["Deleted", "C40"])
        #expect(choices.map(\.status) == [.notFound, .found(item(.grinder, "C40"))])
    }

    @Test func `a stored choice isn't called missing if the store can't be read`() {
        let choices = MachineCare.storedChoices(named: ["C40"], in: nil)

        #expect(choices.map(\.name) == ["C40"])
        #expect(choices.map(\.status) == [.unknown])
    }

    @Test func `the grinder used most is suggested first`() throws {
        insert("Machine", .machine, totalUses: 900)
        insert("A", .grinder, totalUses: 10)
        insert("B", .grinder, totalUses: 300)
        insert("C", .grinder, totalUses: 20)

        #expect(try machineCare().suggestion?.name == "B")
    }

    // Otherwise the widget would show one and its link would open the other.
    @Test func `only equipment that can be found by its name is suggested`() {
        let sameType = MachineCare(items: [item(.grinder, "Same", brand: "A", totalUses: 10),
                                           item(.grinder, "Same", brand: "B", totalUses: 300)])
        let otherType = MachineCare(items: [item(.machine, "Same", totalUses: 10), item(.grinder, "Same", totalUses: 300),
                                            item(.grinder, "Other", totalUses: 5)])

        #expect(sameType.suggestion?.brand == "A")
        #expect(otherType.suggestion?.name == "Other")
    }

    @Test func `without a grinder, the machine used most is suggested`() throws {
        insert("A", .machine, totalUses: 10)
        insert("B", .machine, totalUses: 300)
        insert("Kettle", .kettle)

        #expect(try machineCare().suggestion?.name == "B")
    }

    @Test func `without a grinder and a machine, the first equipment is suggested`() throws {
        #expect(try machineCare().suggestion == nil)

        insert("Frother", .milkFrother)
        insert("Kettle", .kettle)

        #expect(try machineCare().suggestion?.name == "Kettle")
    }
}
