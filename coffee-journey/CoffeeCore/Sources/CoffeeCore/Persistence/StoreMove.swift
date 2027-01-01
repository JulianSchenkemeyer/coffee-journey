//
//  StoreMove.swift
//  coffee-journey
//

import Foundation
import OSLog


/// Moves the store from a place where an earlier version kept it into its current folder in the
/// app group.
///
/// SwiftData would also copy the store there by itself, but without the copy that has to be made
/// before a migration. The store may only be moved while no container has it open.
struct StoreMove {
    let oldURL: URL
    /// The folder of the new store must contain nothing else, because it is replaced as a whole.
    let newURL: URL

    private var old: StoreBackup { StoreBackup(storeURL: oldURL) }
    private var new: StoreBackup { StoreBackup(storeURL: newURL) }

    private var newDirectory: URL { newURL.deletingLastPathComponent() }

    /// Holds files that are still being copied, so that `newDirectory` never has only some of them.
    private var partialDirectory: URL {
        newDirectory.appendingPathExtension("partial")
    }

    /// Exists from the move until the old files are deleted. Without it, files in the old place
    /// were put there later by an earlier version of the app, and must not be deleted. Names the old
    /// store, because there can be stores in several old places and only one of them was moved.
    private var markerName: String { oldURL.lastPathComponent + "-not-deleted" }
    private var marker: URL { newDirectory.appending(path: markerName) }

    /// The files of the old store and of its copy from before a migration, as far as they exist.
    var existingOldFiles: [URL] {
        // Both copies have the same file names. If there are two, the older one was copied during
        // the move, so the newer one is enough.
        StoreFiles.exists(new.copyURL) ? StoreFiles.existing(of: oldURL) : old.existingFiles
    }

    /// Call before opening the new store. Copies the old one if there is no new one yet.
    func copyStore() throws {
        // Without an old store this is a new install, and SwiftData creates the folder itself.
        guard !StoreFiles.exists(newURL), StoreFiles.exists(oldURL) else { return }

        let fileManager = FileManager.default
        try? fileManager.removeItem(at: partialDirectory)
        do {
            try fileManager.createDirectory(at: partialDirectory, withIntermediateDirectories: true)
            let target = partialDirectory.appending(path: newURL.lastPathComponent)
            try StoreFiles.copy(from: oldURL, to: target)
            // Left by a failed migration. It is the last good state, so it has to come along.
            if StoreFiles.exists(old.directory) {
                try fileManager.copyItem(at: old.directory, to: StoreBackup(storeURL: target).directory)
            }
            try Data().write(to: partialDirectory.appending(path: markerName))
            try replaceNewDirectory()
        } catch {
            try? fileManager.removeItem(at: partialDirectory)
            throw error
        }
    }

    /// Call once the new store is open. The old one is not needed anymore then.
    func deleteOldStore() {
        guard StoreFiles.exists(marker) else { return }
        do {
            for file in StoreFiles.existing(of: oldURL) + [old.directory, old.partialDirectory] where StoreFiles.exists(file) {
                try FileManager.default.removeItem(at: file)
            }
            try FileManager.default.removeItem(at: marker)
        } catch {
            Logger.persistence.error("Could not delete the old store: \(String(reflecting: error), privacy: .public)")
        }
    }

    /// Happens in one step, and fails if the new folder already contains something.
    /// `FileManager` would also fail if the folder is empty.
    private func replaceNewDirectory() throws {
        let result = rename(
            partialDirectory.path(percentEncoded: false),
            newDirectory.path(percentEncoded: false)
        )
        guard result == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    }
}
