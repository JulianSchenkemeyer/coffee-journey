//
//  StoreFiles.swift
//  coffee-journey
//

import Foundation


/// The files that make up a store on disk.
enum StoreFiles {
    /// SQLite keeps recent changes in the `-wal` file, so the main file alone is not enough.
    private static let suffixes = ["", "-wal", "-shm"]

    static func existing(of store: URL) -> [URL] {
        suffixes.map { url(of: store, suffix: $0) }.filter(exists)
    }

    static func copy(from source: URL, to target: URL) throws {
        for suffix in suffixes where exists(url(of: source, suffix: suffix)) {
            try FileManager.default.copyItem(at: url(of: source, suffix: suffix), to: url(of: target, suffix: suffix))
        }
    }

    static func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    private static func url(of store: URL, suffix: String) -> URL {
        store.deletingLastPathComponent().appending(path: store.lastPathComponent + suffix)
    }
}
