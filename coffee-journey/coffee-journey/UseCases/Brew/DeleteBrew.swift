//
//  DeleteBrew.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 17.02.26.
//
import Foundation
import SwiftData


/// Deletes a brew and takes back what saving it changed on the coffee and the equipment.
/// The recipe keeps its ranges, because they don't record which brew widened them.
@MainActor struct DeleteBrew {
    let brewRepository: BrewRepository
    let coffeeRepository: CoffeeRepository
    let equipmentRepository: EquipmentRepository
    let transaction: any PersistenceTransaction

    func callAsFunction(brew: Brew) async throws {
        try await transaction.perform {
            // A second tap on an already deleted brew must not give its beans back twice.
            guard !brew.isDeleted, brew.modelContext != nil else { return }

            if let coffee = brew.coffee {
                try takeBack(brew, from: coffee)
            }
            for equipment in [brew.recipe?.grinder, brew.recipe?.brewer].compactMap(\.self) {
                try takeBackUse(on: brew.date, from: equipment)
            }
            try brewRepository.delete(brew)
        }
    }

    private func takeBack(_ brew: Brew, from coffee: Coffee) throws {
        coffee.totalBrews = max(0, coffee.totalBrews - 1)

        // Beans from before the last refill are already accounted for by that refill.
        if brew.date >= coffee.latestRefillDate {
            coffee.brewsSinceRefill = max(0, coffee.brewsSinceRefill - 1)

            // Emptying a coffee stores no date, so it's unknown whether an empty coffee
            // was emptied after this brew. It stays empty.
            if coffee.amountLeft > 0 {
                coffee.amountLeft = (coffee.amountLeft + brew.amountCoffee).roundTo(places: 1)
            }
        }
        _ = try coffeeRepository.update(coffee)
    }

    private func takeBackUse(on date: Date, from equipment: Equipment) throws {
        equipment.totalUses = equipment.totalUses.map { max(0, $0 - 1) }

        // Maintenance resets this counter, so only later brews are part of it.
        if date >= equipment.lastMaintenance ?? .distantPast {
            equipment.usesSinceLastMaintenance = equipment.usesSinceLastMaintenance.map { max(0, $0 - 1) }
        }
        _ = try equipmentRepository.update(equipment)
    }
}
