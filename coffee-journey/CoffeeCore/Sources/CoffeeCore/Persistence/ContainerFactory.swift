//
//  ContainerFactory.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 16.11.25.
//

import Foundation
import OSLog
import SwiftData


public enum ContainerFactory {
    private static let isPreview = ProcessInfo.processInfo
            .environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

    /// Must be the same as in the entitlements of every target that opens the store.
    private static let appGroup = "group.com.jschenkemeyer.coffee-journey"

    /// Where the store was before it moved to the app group.
    private static let oldStoreURL = URL.applicationSupportDirectory.appending(path: "default.store")

    /// The store has a folder of its own, because `StoreMove` replaces it as a whole.
    /// `nil` if the entitlement for the app group is missing.
    private static var storeURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appending(path: "Store/coffee-journey.store")
    }

    private struct MissingAppGroup: Error {}

    /// The files of the store on disk and of its copy from before a migration, as far as they
    /// exist. Includes those in the old place.
    public static var storeFiles: [URL] {
        guard let storeURL else { return StoreBackup(storeURL: oldStoreURL).existingFiles }
        return StoreMove(oldURL: oldStoreURL, newURL: storeURL).existingFiles
    }
    
    /// Opens the store on disk, and migrates it if it has an older schema. The store is copied
    /// before a migration, and not migrated if that fails. The copy is deleted once the store is
    /// open.
    ///
    /// If there is no store yet but one at `oldStoreURL`, that one is moved first. It is deleted
    /// once the new one is open.
    static func open(
        _ configuration: ModelConfiguration,
        movingFrom oldStoreURL: URL? = nil,
        migrationPlan: any SchemaMigrationPlan.Type = CoffeeJourneyMigrationPlan.self
    ) throws(StoreOpeningError) -> ModelContainer {
        let start = Date.now
        let backup = StoreBackup(storeURL: configuration.url)
        let move = oldStoreURL.map { StoreMove(oldURL: $0, newURL: configuration.url) }

        do {
            do {
                try move?.copyStore()
            } catch {
                throw StoreOpeningError.moveFailed(error)
            }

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
            move?.deleteOldStore()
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
            try openInAppGroup()
        }
    }

    private static func openInAppGroup() throws(StoreOpeningError) -> ModelContainer {
        // Opening the old store instead would split the data once the app group is back.
        guard let storeURL else { throw .openFailed(MissingAppGroup(), startedAt: .now) }
        return try open(ModelConfiguration(url: storeURL), movingFrom: oldStoreURL)
    }
}
