//
//  MachineCare.swift
//  coffee-journey
//

import Foundation
import SwiftData


/// All equipment with its use and last maintenance, in the order of a list to choose from. Holds plain
/// values, because a widget shows them after its store is closed.
public nonisolated struct MachineCare: Equatable, Sendable {
    public struct Item: Equatable, Sendable {
        public let name: String
        public let brand: String
        public let type: EquipmentType
        /// `nil` if uses aren't counted (`Equipment.countsUses`). Without a maintenance, all uses so far.
        public let usesSinceMaintenance: Int?
        /// `nil` if uses aren't counted.
        public let totalUses: Int?
        /// `nil` if the equipment was never maintained.
        public let lastMaintenance: Date?

        public init(name: String, brand: String, type: EquipmentType, usesSinceMaintenance: Int?,
                    totalUses: Int?, lastMaintenance: Date?) {
            self.name = name
            self.brand = brand
            self.type = type
            self.usesSinceMaintenance = usesSinceMaintenance
            self.totalUses = totalUses
            self.lastMaintenance = lastMaintenance
        }

        /// Calendar days, as on the page of the equipment. `nil` if it was never maintained.
        public func daysSinceMaintenance(on date: Date, calendar: Calendar = .current) -> Int? {
            lastMaintenance.map { max(0, calendar.days(from: $0, to: date)) }
        }

        /// The number to show. Equipment whose uses aren't counted has its days, also if the total is preferred.
        /// `nil` if it was never maintained either.
        public func count(prefersTotal: Bool, on date: Date, calendar: Calendar = .current) -> Count? {
            guard let usesSinceMaintenance, let totalUses else {
                return daysSinceMaintenance(on: date, calendar: calendar).map { .daysSinceMaintenance($0) }
            }
            if prefersTotal { return .totalUses(totalUses) }
            return lastMaintenance == nil ? .usesSoFar(usesSinceMaintenance) : .usesSinceMaintenance(usesSinceMaintenance)
        }

        /// Until then, day and month are enough to know which date is meant.
        public func lastMaintenanceNeedsYear(on date: Date, calendar: Calendar = .current) -> Bool {
            guard let lastMaintenance,
                  let yearLater = calendar.date(byAdding: .year, value: 1, to: calendar.startOfDay(for: lastMaintenance))
            else { return false }
            return date >= yearLater
        }
    }

    /// A number together with what it counts.
    public enum Count: Equatable, Sendable {
        case usesSinceMaintenance(Int)
        /// The equipment was never maintained.
        case usesSoFar(Int)
        case totalUses(Int)
        case daysSinceMaintenance(Int)
    }

    /// What a widget shows for its choice.
    public enum Selection: Equatable, Sendable {
        case equipment(Item)
        /// The chosen equipment was deleted or renamed.
        case notFound
        case noEquipment
    }

    /// A name that a widget has stored, and what is known about it.
    public struct StoredChoice: Equatable, Sendable {
        public enum Status: Equatable, Sendable {
            case found(Item)
            /// The equipment was deleted or renamed.
            case notFound
            /// The store can't be read, so the equipment may still exist.
            case unknown
        }

        public let name: String
        public let status: Status
    }

    /// Sorted by type, in the order of the shelf in the app, and then by name and brand.
    public let items: [Item]

    public init(items: [Item]) {
        self.items = items.sorted { Self.order($0) < Self.order($1) }
    }

    private static func order(_ item: Item) -> (Int, String, String) {
        (EquipmentType.allCases.firstIndex(of: item.type) ?? 0, item.name, item.brand)
    }

    @MainActor public init(in context: ModelContext) throws {
        self.init(items: try context.fetch(FetchDescriptor<Equipment>()).map(Item.init))
    }

    /// The items that `item(named:)` can find, for a list to choose from.
    public var choices: [Item] {
        var names: Set<String> = []
        return items.filter { names.insert($0.name).inserted }
    }

    /// The first one if several have the same name. `nil` if the equipment was deleted or renamed.
    public func item(named name: String) -> Item? {
        items.first { $0.name == name }
    }

    /// The equipment that `item(named:)` describes, so that a link opens the page of what the widget shows.
    @MainActor public static func equipment(named name: String, in context: ModelContext) throws -> Equipment? {
        try context.fetch(FetchDescriptor<Equipment>(predicate: #Predicate { $0.name == name }))
            .min { order(Item($0)) < order(Item($1)) }
    }

    /// `name` is `nil` until something is chosen. Never replaces a choice by other equipment, which could go unnoticed.
    public func selection(named name: String?) -> Selection {
        guard let suggestion else { return .noEquipment }
        guard let name else { return .equipment(suggestion) }
        return item(named: name).map { .equipment($0) } ?? .notFound
    }

    /// Has a result for every name. iOS drops a choice without one, and the widget couldn't tell it
    /// from one where nothing was chosen yet.
    public static func storedChoices(named names: [String], in machineCare: MachineCare?) -> [StoredChoice] {
        names.map { name in
            guard let machineCare else { return StoredChoice(name: name, status: .unknown) }
            return StoredChoice(name: name, status: machineCare.item(named: name).map { .found($0) } ?? .notFound)
        }
    }

    /// What to show until something is chosen: the grinder used most, because its dirt can't be seen.
    /// Without one, the machine used most or the first equipment of the list. `nil` without equipment.
    /// Only from the choices, so that the link of the widget opens the same equipment.
    public var suggestion: Item? {
        mostUsed(.grinder) ?? mostUsed(.machine) ?? choices.first
    }

    private func mostUsed(_ type: EquipmentType) -> Item? {
        choices.filter { $0.type == type }.max { ($0.totalUses ?? 0) < ($1.totalUses ?? 0) }
    }
}

private extension MachineCare.Item {
    @MainActor init(_ equipment: Equipment) {
        self.init(
            name: equipment.name,
            brand: equipment.brand,
            type: equipment.type,
            usesSinceMaintenance: equipment.countsUses ? equipment.usesSinceLastMaintenance ?? 0 : nil,
            totalUses: equipment.countsUses ? equipment.totalUses ?? 0 : nil,
            lastMaintenance: equipment.lastMaintenance
        )
    }
}
