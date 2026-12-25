//
//  ContainerFactoryTests.swift
//  coffee-journey
//

import Foundation
import Testing
import SwiftData
@testable import coffee_journey


@MainActor
struct ContainerFactoryTests {

    // MARK: - Helpers

    private struct MigrationTestError: Error {}

    // Changes the store like a migration that got halfway, then fails.
    private enum FailingMigrationPlan: SchemaMigrationPlan {
        static var schemas: [any VersionedSchema.Type] { CoffeeJourneyMigrationPlan.schemas }
        static var stages: [MigrationStage] {
            CoffeeJourneyMigrationPlan.stages.dropLast() + [
                .custom(
                    fromVersion: SchemaV5.self,
                    toVersion: SchemaV6.self,
                    willMigrate: { context in
                        try context.fetch(FetchDescriptor<SchemaV5.Equipment>()).forEach { $0.name = "Half migrated" }
                        try context.save()
                        throw MigrationTestError()
                    },
                    didMigrate: nil
                )
            ]
        }
    }

    // Every test gets its own folder, because the copy is stored next to the store.
    private func withStore(_ test: (ModelConfiguration, StoreBackup) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "store-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let url = folder.appending(path: "test.store")
        try test(ModelConfiguration(url: url), StoreBackup(storeURL: url))
    }

    private func seedV5Store(_ configuration: ModelConfiguration, equipment name: String = "C40") throws {
        let container = try ModelContainer(for: Schema(versionedSchema: SchemaV5.self), configurations: configuration)
        let context = ModelContext(container)
        context.insert(SchemaV5.Equipment(name: name, brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: ""))
        try context.save()
    }

    private func equipmentNamesInCopy(_ backup: StoreBackup) throws -> [String] {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV5.self),
            configurations: ModelConfiguration(url: backup.copyURL)
        )
        return try ModelContext(container).fetch(FetchDescriptor<SchemaV5.Equipment>()).map(\.name)
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    // MARK: - Copy before a migration

    @Test func newStoreIsNotCopied() throws {
        try withStore { configuration, backup in
            _ = try ContainerFactory.open(configuration)

            #expect(exists(configuration.url))
            #expect(!exists(backup.copyURL))
        }
    }

    @Test func currentStoreIsNotCopiedWhenReopened() throws {
        try withStore { configuration, backup in
            do {
                let context = ModelContext(try ContainerFactory.open(configuration))
                context.insert(Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: ""))
                try context.save()
            }

            let context = ModelContext(try ContainerFactory.open(configuration))

            #expect(try context.fetchCount(FetchDescriptor<Equipment>()) == 1)
            #expect(!exists(backup.copyURL))
        }
    }

    @Test func copyIsDeletedAfterASuccessfulMigration() throws {
        try withStore { configuration, backup in
            try seedV5Store(configuration)

            let context = ModelContext(try ContainerFactory.open(configuration))

            #expect(try context.fetch(FetchDescriptor<Equipment>()).map(\.name) == ["C40"])
            let folder = configuration.url.deletingLastPathComponent()
            let files = try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
            #expect(files.allSatisfy { $0.hasPrefix("test.store") })
            #expect(!exists(backup.copyURL))
        }
    }

    // MARK: - Failures

    @Test func failedMigrationKeepsTheFirstCopyAcrossAttempts() throws {
        try withStore { configuration, backup in
            try seedV5Store(configuration)

            for _ in 1...2 {
                #expect {
                    try ContainerFactory.open(configuration, migrationPlan: FailingMigrationPlan.self)
                } throws: { error in
                    guard case StoreOpeningError.openFailed(_, let cause) = error else { return false }
                    // SwiftData itself does not say why a migration failed.
                    return cause?.contains("MigrationTestError") == true
                }
            }

            #expect(try equipmentNamesInCopy(backup) == ["C40"])
        }
    }

    @Test func storeCanBeOpenedAfterAFailedMigration() throws {
        try withStore { configuration, backup in
            try seedV5Store(configuration)
            #expect(throws: StoreOpeningError.self) {
                try ContainerFactory.open(configuration, migrationPlan: FailingMigrationPlan.self)
            }

            let context = ModelContext(try ContainerFactory.open(configuration))

            #expect(try context.fetchCount(FetchDescriptor<Equipment>()) == 1)
            #expect(!exists(backup.copyURL))
        }
    }

    @Test func storeIsNotMigratedWhenItCannotBeCopied() throws {
        try withStore { configuration, backup in
            try seedV5Store(configuration)
            // A folder without write permission makes the copy fail, like a full disk would.
            let folder = configuration.url.deletingLastPathComponent().path(percentEncoded: false)
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder)
            defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder) }

            #expect {
                try ContainerFactory.open(configuration)
            } throws: { error in
                guard case StoreOpeningError.copyFailed = error else { return false }
                return true
            }

            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder)
            #expect(!exists(backup.copyURL))
            let container = try ModelContainer(for: Schema(versionedSchema: SchemaV5.self), configurations: configuration)
            #expect(try ModelContext(container).fetchCount(FetchDescriptor<SchemaV5.Equipment>()) == 1)
        }
    }

    @Test func damagedStoreThrowsAndIsLeftUntouched() throws {
        try withStore { configuration, _ in
            let damaged = Data(repeating: 7, count: 8_192)
            try damaged.write(to: configuration.url)

            #expect {
                try ContainerFactory.open(configuration)
            } throws: { error in
                guard case StoreOpeningError.openFailed = error else { return false }
                return true
            }

            #expect(try Data(contentsOf: configuration.url) == damaged)
        }
    }
}
