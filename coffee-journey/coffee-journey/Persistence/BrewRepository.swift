//
//  BrewRepository.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 18.02.26.
//
import Foundation
import SwiftData


protocol BrewRepository {
    func delete(_ brew: Brew) throws
}


// Brews are created via Coffee.brews.append, not via a standalone create call,
// so SwiftDataBrewRepository deliberately does not inherit from SwiftDataRepositoryBase
// (which would expose unused create and update methods).
@MainActor
final class SwiftDataBrewRepository: BrewRepository {
    private let persistenceContext: SwiftDataPersistenceContext
    private var context: ModelContext { persistenceContext.modelContext }

    init(persistenceContext: SwiftDataPersistenceContext) {
        self.persistenceContext = persistenceContext
    }

    func delete(_ brew: Brew) throws {
        context.delete(brew)
        do {
            try persistenceContext.commitOrDefer()
        } catch {
            throw PersistenceError.deleteFailed
        }
    }
}
