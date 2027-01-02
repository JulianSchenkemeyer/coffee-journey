//
//  WidgetReloaderTests.swift
//  coffee-journey
//

import CoffeeCore
import SwiftData
import Testing
@testable import coffee_journey


struct WidgetReloaderTests {
    private let container = ContainerFactory.createInMemory()

    @Test func `widgets are reloaded once the store is open`() {
        var reloads = 0
        let reloader = WidgetReloader(context: ModelContext(container)) { reloads += 1 }

        withExtendedLifetime(reloader) {
            #expect(reloads == 1)
        }
    }

    @Test func `widgets are reloaded after every save`() throws {
        let context = ModelContext(container)
        var reloads = 0
        let reloader = WidgetReloader(context: context) { reloads += 1 }
        reloads = 0

        for _ in 1...2 {
            context.insert(Recipe(temperature: 93, grindSetting: 12, extractionTime: 28, input: 18, output: 36))
            try context.save()
        }

        withExtendedLifetime(reloader) {
            #expect(reloads == 2)
        }
    }
}
