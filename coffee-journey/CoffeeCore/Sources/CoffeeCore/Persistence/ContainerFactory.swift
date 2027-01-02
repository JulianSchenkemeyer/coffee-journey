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
    private typealias CurrentSchema = SchemaV6

    private static let isPreview = ProcessInfo.processInfo
            .environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

    /// Must be the same as in the entitlements of every target that opens the store.
    private static let appGroup = "group.com.jschenkemeyer.coffee-journey"

    /// `nil` if the entitlement for the app group is missing.
    private static var groupURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }

    /// Inside `Library`, because Xcode can't copy files from the root of an app group on a device.
    /// The store has a folder of its own, because `StoreMove` replaces it as a whole.
    static func storeURL(inGroup group: URL) -> URL {
        group.appending(path: "Library/Application Support/Store/shared.store")
    }

    /// Where earlier versions kept the store, the latest place first. Every store needs its own
    /// file name, so that they can be told apart and exported into the same folder.
    static func oldStoreURLs(inGroup group: URL?) -> [URL] {
        [
            group?.appending(path: "Store/coffee-journey.store"),
            URL.applicationSupportDirectory.appending(path: "default.store"),
        ].compactMap(\.self)
    }

    private struct MissingAppGroup: Error {}

    /// The files of the store on disk and of its copy from before a migration, as far as they
    /// exist. Includes those in the old places.
    public static var storeFiles: [URL] {
        let oldStoreURLs = oldStoreURLs(inGroup: groupURL)
        guard let groupURL else {
            return oldStoreURLs.flatMap { StoreBackup(storeURL: $0).existingFiles }
        }
        return files(of: storeURL(inGroup: groupURL), movedFrom: oldStoreURLs)
    }

    static func files(of storeURL: URL, movedFrom oldStoreURLs: [URL]) -> [URL] {
        StoreBackup(storeURL: storeURL).existingFiles
            + oldStoreURLs.flatMap { StoreMove(oldURL: $0, newURL: storeURL).existingOldFiles }
    }
    
    /// Opens the store on disk, and migrates it if it has an older schema. The store is copied
    /// before a migration, and not migrated if that fails. The copy is deleted once the store is
    /// open.
    ///
    /// If there is no store yet, the first one that exists in `oldStoreURLs` is moved. It is deleted
    /// once the new one is open.
    static func open(
        _ configuration: ModelConfiguration,
        movingFrom oldStoreURLs: [URL] = [],
        migrationPlan: any SchemaMigrationPlan.Type = CoffeeJourneyMigrationPlan.self
    ) throws(StoreOpeningError) -> ModelContainer {
        let start = Date.now
        let backup = StoreBackup(storeURL: configuration.url)
        let moves = oldStoreURLs.map { StoreMove(oldURL: $0, newURL: configuration.url) }

        do {
            do {
                // Once one is moved, the others do nothing.
                for move in moves { try move.copyStore() }
            } catch {
                throw StoreOpeningError.moveFailed(error)
            }

            if try backup.needsMigration(to: CurrentSchema.models) {
                do {
                    try backup.copyStore()
                } catch {
                    throw StoreOpeningError.copyFailed(error)
                }
            }

            let container = try ModelContainer(
                for: Schema(CurrentSchema.models),
                migrationPlan: migrationPlan,
                configurations: [configuration]
            )
            backup.deleteCopy()
            for move in moves { move.deleteOldStore() }
            return container
        } catch {
            let openingError = error as? StoreOpeningError
                ?? .openFailed(error, startedAt: start)
            Logger.persistence.fault("\(openingError.content.title, privacy: .public): \(openingError.technicalDetails, privacy: .public)")
            throw openingError
        }
    }
    
    
    /// Opens the store for a widget, which may only read it. `nil` if the app has to be opened first,
    /// because there is no store yet or it has another schema.
    ///
    /// Never creates, moves or migrates the store. An empty one would keep `StoreMove` from copying
    /// the old data, and only the app makes a copy before a migration.
    public static func openForReading() -> ModelContainer? {
        guard let groupURL else {
            Logger.persistence.fault("The entitlement for the app group is missing")
            return nil
        }
        return openForReading(at: storeURL(inGroup: groupURL))
    }

    static func openForReading(at storeURL: URL) -> ModelContainer? {
        guard StoreFiles.exists(storeURL) else { return nil }
        do {
            guard try !StoreBackup(storeURL: storeURL).needsMigration(to: CurrentSchema.models) else { return nil }
            return try ModelContainer(
                for: Schema(CurrentSchema.models),
                configurations: [ModelConfiguration(url: storeURL, allowsSave: false)]
            )
        } catch {
            Logger.persistence.error("Could not open the store for reading: \(String(reflecting: error), privacy: .public)")
            return nil
        }
    }

    public static func createInMemory() -> ModelContainer {
        do {
            return try ModelContainer(
                for: Schema(CurrentSchema.models),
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
        guard let groupURL else { throw .openFailed(MissingAppGroup(), startedAt: .now) }
        return try open(
            ModelConfiguration(url: storeURL(inGroup: groupURL)),
            movingFrom: oldStoreURLs(inGroup: groupURL)
        )
    }
}
