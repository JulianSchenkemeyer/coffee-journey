//
//  WidgetStore.swift
//  coffee-journey-widgets
//

import CoffeeCore
import OSLog
import SwiftData
import WidgetKit


/// How widgets read the store of the app.
enum WidgetStore {
    /// `nil` if the store can't be read until the app has been opened.
    ///
    /// Opens the store every time, so that it isn't kept open while the app migrates it. `read` has to
    /// return plain values, because the store is closed afterwards.
    static func read<Value: Sendable>(_ read: (ModelContext) throws -> Value) -> Value? {
        guard let container = ContainerFactory.openForReading() else { return nil }
        do {
            return try read(ModelContext(container))
        } catch {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "coffee-journey", category: "Widgets")
                .error("Could not read the store: \(String(reflecting: error), privacy: .public)")
            return nil
        }
    }
}

extension TimelineReloadPolicy {
    /// For a widget that couldn't read the store. The app reloads it after every save, but opening an
    /// app that is still in memory reloads nothing.
    nonisolated static func retry(after date: Date) -> TimelineReloadPolicy {
        .after(date.addingTimeInterval(15 * 60))
    }
}
