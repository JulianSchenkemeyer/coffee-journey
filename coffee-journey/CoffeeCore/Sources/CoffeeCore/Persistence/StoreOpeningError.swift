//
//  StoreOpeningError.swift
//  coffee-journey
//

import Foundation
import OSLog


/// Why the store could not be opened at launch. Keeps the original error for the log and for support.
public nonisolated enum StoreOpeningError: PresentableError {
    /// The store could not be copied from its old place into the app group. It is still there.
    case moveFailed(any Error)
    /// The store needs a migration, but could not be copied first. It was not migrated.
    case copyFailed(any Error)
    /// SwiftData reports only a general error. `coreDataLog(since:)` may tell more about an
    /// attempt that began at `startedAt`.
    case openFailed(any Error, startedAt: Date)

    public var content: (title: String, description: String) {
        switch self {
        case .moveFailed:
            return (
                title: "Your Data Can't Be Moved",
                description: "Your data needs to move to a new place on this iPhone, but it could not be copied there. Nothing was changed. If storage is almost full, free up some space and try again."
            )
        case .copyFailed:
            return (
                title: "Your Data Can't Be Updated",
                description: "Your data needs an update, but it could not be copied to a safe place first. Nothing was changed. If storage is almost full, free up some space and try again."
            )
        case .openFailed:
            return (
                title: "Your Data Can't Be Opened",
                description: "Your data is still on this iPhone. Don't delete the app, because that would delete it too. Export your data to keep a copy."
            )
        }
    }

    public var technicalDetails: String {
        switch self {
        case .moveFailed(let error), .copyFailed(let error): String(reflecting: error)
        case .openFailed(let error, _): String(reflecting: error)
        }
    }

    /// The errors Core Data has logged in this process since `date`. Reading the log can take
    /// seconds and may miss entries, so it runs in the background and is only an addition.
    @concurrent public static func coreDataLog(since date: Date) async -> String? {
        guard let store = try? OSLogStore(scope: .currentProcessIdentifier),
              let entries = try? store.getEntries(
                at: store.position(date: date),
                matching: NSPredicate(format: "subsystem == 'com.apple.coredata'")
              )
        else { return nil }

        let messages = entries
            .compactMap { $0 as? OSLogEntryLog }
            .filter { $0.date >= date && ($0.level == .error || $0.level == .fault) }
            .map(\.composedMessage)
        return messages.isEmpty ? nil : messages.joined(separator: "\n")
    }
}
