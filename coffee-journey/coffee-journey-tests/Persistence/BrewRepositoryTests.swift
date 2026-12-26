//
//  BrewRepositoryTest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 08.03.26.
//
import Foundation
import Testing
import SwiftData
@testable import coffee_journey


@MainActor
struct SwiftDataBrewRepositoryTests {

    // MARK: - Helpers

    private func prepareEnvironment() throws -> (SwiftDataBrewRepository, ModelContext) {
        let container = ContainerFactory.createInMemory()
        let context = ModelContext(container)
        let persistenceContext = SwiftDataPersistenceContext(modelContext: context)
        let repository = SwiftDataBrewRepository(persistenceContext: persistenceContext)
        return (repository, context)
    }

    private func insertBrew(into context: ModelContext) throws -> Brew {
        let brew = Brew(
            date: .now,
            beanAge: 10,
            amountCoffee: 18.0,
            grindSetting: 9.0,
            temperature: 96,
            extractionTime: 30,
            taste: BrewTaste.balanced.rawValue,
            output: 33.0,
            rating: .thumbsDown
        )
        context.insert(brew)
        try context.save()
        return brew
    }

    // MARK: - Delete

    @Test func deleteRemovesBrewFromStore() throws {
        let (repository, context) = try prepareEnvironment()
        let brew = try insertBrew(into: context)

        try repository.delete(brew)

        let remaining = try context.fetch(FetchDescriptor<Brew>())
        #expect(remaining.isEmpty)
    }

    @Test func deletingNonExistentBrewDoesNotThrow() throws {
        let (repository, context) = try prepareEnvironment()
        let brew = try insertBrew(into: context)
        context.delete(brew)          // delete directly, without saving
        try context.save()

        // deleting an already-deleted model should not throw
        #expect(throws: Never.self) {
            try repository.delete(brew)
        }
    }
}
