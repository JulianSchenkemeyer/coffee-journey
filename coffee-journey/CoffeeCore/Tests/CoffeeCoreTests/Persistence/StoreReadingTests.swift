//
//  StoreReadingTests.swift
//  coffee-journey
//

import Foundation
import SwiftData
import Testing
@testable import CoffeeCore


/// How widgets open the store. They must leave everything else to the app.
struct StoreReadingTests {

    private func withStoreURL(_ test: (URL) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "reading-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try test(folder.appending(path: "Store/shared.store"))
    }

    private func insertEquipment(_ name: String, in container: ModelContainer) throws {
        let context = ModelContext(container)
        context.insert(Equipment(name: name, brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: ""))
        try context.save()
    }

    private func equipmentNames(in container: ModelContainer?) throws -> [String] {
        try ModelContext(#require(container)).fetch(FetchDescriptor<Equipment>()).map(\.name).sorted()
    }

    @Test func `a widget sees what the app saves while it is open`() throws {
        try withStoreURL { url in
            let app = try ContainerFactory.open(ModelConfiguration(url: url))
            try insertEquipment("C40", in: app)
            #expect(try equipmentNames(in: ContainerFactory.openForReading(at: url)) == ["C40"])

            try insertEquipment("K6", in: app)
            #expect(try equipmentNames(in: ContainerFactory.openForReading(at: url)) == ["C40", "K6"])
        }
    }

    @Test func `recipes that were never used have the same order in the app and the widget`() throws {
        try withStoreURL { url in
            let app = ModelContext(try ContainerFactory.open(ModelConfiguration(url: url)))
            let coffee = Coffee(
                name: "Coffee", roaster: "Roaster", roastCategory: "medium", amount: 250, amountLeft: 100,
                lastRefill: .now, brews: [], recipes: [], totalBrews: 0, brewsSinceRefill: 0,
                roastDate: .now, rating: 3, notes: ""
            )
            app.insert(coffee)
            for temperature in 88...95 {
                let recipe = Recipe(temperature: temperature, grindSetting: 12, extractionTime: 28, input: 18, output: 36)
                app.insert(recipe)
                recipe.coffee = coffee
            }
            try app.save()

            let expected = coffee.recentRecipes.map(\.minTemperature)
            #expect(expected.count == 8)
            for _ in 1...3 {
                let widget = ModelContext(try #require(ContainerFactory.openForReading(at: url)))
                let sameCoffee = try #require(try widget.fetch(FetchDescriptor<Coffee>()).first)
                #expect(sameCoffee.recentRecipes.map(\.minTemperature) == expected)
                #expect(sameCoffee.lastUsedRecipe?.minTemperature == coffee.lastUsedRecipe?.minTemperature)
            }
        }
    }

    @Test func `a widget can't change the store`() throws {
        try withStoreURL { url in
            let app = try ContainerFactory.open(ModelConfiguration(url: url))
            let widget = try #require(ContainerFactory.openForReading(at: url))

            #expect(throws: (any Error).self) { try insertEquipment("C40", in: widget) }
            #expect(try equipmentNames(in: app).isEmpty)
        }
    }

    @Test func `a missing store is not created`() throws {
        try withStoreURL { url in
            #expect(ContainerFactory.openForReading(at: url) == nil)
            // Even an empty folder must not appear, because the app moves the old store there.
            #expect(!StoreFiles.exists(url.deletingLastPathComponent()))
        }
    }

    @Test func `an older store is left for the app to migrate`() throws {
        try withStoreURL { url in
            let schema = Schema(versionedSchema: SchemaV5.self)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            do {
                let container = try ModelContainer(for: schema, configurations: ModelConfiguration(url: url))
                let context = ModelContext(container)
                context.insert(SchemaV5.Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: ""))
                try context.save()
            }

            #expect(ContainerFactory.openForReading(at: url) == nil)

            #expect(try StoreBackup(storeURL: url).needsMigration(to: SchemaV6.models))
            #expect(try equipmentNames(in: ContainerFactory.open(ModelConfiguration(url: url))) == ["C40"])
            #expect(try equipmentNames(in: ContainerFactory.openForReading(at: url)) == ["C40"])
        }
    }

    @Test func `a damaged store is left untouched`() throws {
        try withStoreURL { url in
            let damaged = Data(repeating: 7, count: 8_192)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try damaged.write(to: url)

            #expect(ContainerFactory.openForReading(at: url) == nil)
            #expect(try Data(contentsOf: url) == damaged)
        }
    }
}
