//
//  ContainerFactory.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 16.11.25.
//

import Foundation
import OSLog
import SwiftData


@MainActor
public enum ContainerFactory {
    private static let isPreview = ProcessInfo.processInfo
            .environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

    private static let defaultConfiguration = ModelConfiguration(isStoredInMemoryOnly: false)

    /// The files of the store on disk and of its copy from before a migration, as far as they exist.
    public static var storeFiles: [URL] {
        StoreBackup(storeURL: defaultConfiguration.url).existingFiles
    }
    
    /// Opens the store on disk, and migrates it if it has an older schema. The store is copied
    /// before a migration, and not migrated if that fails. The copy is deleted once the store is
    /// open.
    static func open(
        _ configuration: ModelConfiguration,
        migrationPlan: any SchemaMigrationPlan.Type = CoffeeJourneyMigrationPlan.self
    ) throws(StoreOpeningError) -> ModelContainer {
        let start = Date.now
        let backup = StoreBackup(storeURL: configuration.url)

        do {
            if try backup.needsMigration(to: SchemaV6.models) {
                do {
                    try backup.copyStore()
                } catch {
                    throw StoreOpeningError.copyFailed(error)
                }
            }

            let container = try ModelContainer(
                for: Schema(SchemaV6.models),
                migrationPlan: migrationPlan,
                configurations: [configuration]
            )
            backup.deleteCopy()
            return container
        } catch {
            let openingError = error as? StoreOpeningError
                ?? .openFailed(error, startedAt: start)
            Logger.persistence.fault("\(openingError.content.title, privacy: .public): \(openingError.technicalDetails, privacy: .public)")
            throw openingError
        }
    }
    
    
    public static func createInMemory() -> ModelContainer {
        do {
            return try ModelContainer(
                for: Schema(SchemaV6.models),
                configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
            )
        } catch {
            fatalError("CreateInMemory failed: \(error)")
        }
    }
    
    public static func openDefault() throws(StoreOpeningError) -> ModelContainer {
        if isPreview {
            createInMemory()
        } else {
            try open(defaultConfiguration)
        }
    }
}
