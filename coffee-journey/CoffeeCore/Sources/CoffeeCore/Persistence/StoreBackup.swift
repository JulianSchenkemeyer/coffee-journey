//
//  StoreBackup.swift
//  coffee-journey
//

import CoreData
import Foundation
import OSLog
import SwiftData


/// Keeps a copy of the store next to it while a migration is unfinished.
///
/// The copy may only be made while no container has the store open. Otherwise the copied
/// files might not match each other.
struct StoreBackup {
    let storeURL: URL

    var directory: URL {
        storeURL.deletingLastPathComponent().appending(path: "MigrationBackup", directoryHint: .isDirectory)
    }

    /// Named differently from the store, so that both can be exported into the same folder.
    var copyURL: URL {
        directory.appending(path: "before-migration.store")
    }

    /// Holds a copy that is still being made or deleted, so that `directory` is always complete.
    var partialDirectory: URL {
        directory.appendingPathExtension("partial")
    }

    /// The files of the store and of its copy, as far as they exist.
    var existingFiles: [URL] {
        StoreFiles.existing(of: storeURL) + StoreFiles.existing(of: copyURL)
    }

    /// Whether opening the store with `models` would migrate it. Throws if the store cannot be read.
    func needsMigration(to models: [any PersistentModel.Type]) throws -> Bool {
        guard StoreFiles.exists(storeURL) else { return false }
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: storeURL)
        // Without a model to compare with, an unnecessary copy is better than a missing one.
        guard let model = NSManagedObjectModel.makeManagedObjectModel(for: models) else { return true }
        return !model.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata)
    }

    /// Call before opening a store that needs a migration.
    func copyStore() throws {
        // A copy only still exists if the last migration failed. The store may have been changed
        // by it, so the copy is the last good state and must not be replaced.
        guard !StoreFiles.exists(directory) else { return }

        let fileManager = FileManager.default
        try? fileManager.removeItem(at: partialDirectory)

        do {
            try fileManager.createDirectory(at: partialDirectory, withIntermediateDirectories: true)
            try StoreFiles.copy(from: storeURL, to: partialDirectory.appending(path: copyURL.lastPathComponent))
            try fileManager.moveItem(at: partialDirectory, to: directory)
        } catch {
            try? fileManager.removeItem(at: partialDirectory)
            throw error
        }
    }

    /// Call once the store is open. The copy is not needed anymore then.
    func deleteCopy() {
        guard StoreFiles.exists(directory) else { return }
        do {
            try? FileManager.default.removeItem(at: partialDirectory)
            try FileManager.default.moveItem(at: directory, to: partialDirectory)
            try FileManager.default.removeItem(at: partialDirectory)
        } catch {
            Logger.persistence.error("Could not delete the copy of the store: \(String(reflecting: error), privacy: .public)")
        }
    }
}

extension Logger {
    static let persistence = Logger(subsystem: Bundle.main.bundleIdentifier ?? "coffee-journey", category: "Persistence")
}
