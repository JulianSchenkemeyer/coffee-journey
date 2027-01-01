//
//  WidgetReloader.swift
//  coffee-journey
//

import Combine
import SwiftData
import WidgetKit


/// Lets the widgets read the store again after every save. Also does so once at the start, because
/// the app may just have moved or migrated the store, which widgets can't read before.
final class WidgetReloader {
    private let saves: AnyCancellable

    init(context: ModelContext, reload: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }) {
        saves = NotificationCenter.default
            .publisher(for: ModelContext.didSave, object: context)
            .sink { _ in reload() }
        reload()
    }
}
