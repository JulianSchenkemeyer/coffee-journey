import Foundation
import SwiftData
import Testing
@testable import CoffeeCore


struct StoreMoveTests {

    // MARK: - Helpers

    private struct MigrationTestError: Error {}

    private enum FailingMigrationPlan: SchemaMigrationPlan {
        static var schemas: [any VersionedSchema.Type] { CoffeeJourneyMigrationPlan.schemas }
        static var stages: [MigrationStage] {
            CoffeeJourneyMigrationPlan.stages.dropLast() + [
                .custom(
                    fromVersion: SchemaV5.self,
                    toVersion: SchemaV6.self,
                    willMigrate: { _ in throw MigrationTestError() },
                    didMigrate: nil
                )
            ]
        }
    }

    private struct Places {
        let root: URL
        var oldURL: URL { root.appending(path: "App/default.store") }
        var group: URL { root.appending(path: "Group") }
        /// The first place in the app group.
        var rootURL: URL { group.appending(path: "Store/coffee-journey.store") }
        var newURL: URL { ContainerFactory.storeURL(inGroup: group) }
        var newParent: URL { newURL.deletingLastPathComponent().deletingLastPathComponent() }
        var partial: URL { newParent.appending(path: "Store.partial") }
        var files: [URL] { ContainerFactory.files(of: newURL, movedFrom: [rootURL, oldURL]) }

        var move: StoreMove { StoreMove(oldURL: oldURL, newURL: newURL) }

        func open(migrationPlan: any SchemaMigrationPlan.Type = CoffeeJourneyMigrationPlan.self) throws -> ModelContainer {
            try ContainerFactory.open(ModelConfiguration(url: newURL), movingFrom: [rootURL, oldURL], migrationPlan: migrationPlan)
        }
    }

    private func withPlaces(_ test: (Places) throws -> Void) throws {
        let places = Places(root: FileManager.default.temporaryDirectory.appending(path: "move-\(UUID().uuidString)"))
        try FileManager.default.createDirectory(at: places.oldURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        // The system creates `Library` in every app group.
        try FileManager.default.createDirectory(at: places.group.appending(path: "Library"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: places.root) }
        try test(places)
    }

    private func seedStore(at url: URL, equipment name: String) throws {
        let context = ModelContext(try ContainerFactory.open(ModelConfiguration(url: url)))
        context.insert(Equipment(name: name, brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: ""))
        try context.save()
    }

    private func seedV5Store(at url: URL, equipment name: String) throws {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV5.self),
            configurations: ModelConfiguration(url: url)
        )
        let context = ModelContext(container)
        context.insert(SchemaV5.Equipment(name: name, brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: ""))
        try context.save()
    }

    private func equipmentNames(in container: ModelContainer) throws -> [String] {
        try ModelContext(container).fetch(FetchDescriptor<Equipment>()).map(\.name)
    }

    private func contents(of folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
    }

    // MARK: - Moving

    @Test func `the old store is moved with its data and then deleted`() throws {
        try withPlaces { places in
            try seedStore(at: places.oldURL, equipment: "C40")

            #expect(try equipmentNames(in: places.open()) == ["C40"])

            #expect(try contents(of: places.oldURL.deletingLastPathComponent()) == [])
            #expect(try contents(of: places.newParent) == ["Store"])
            let files = try contents(of: places.newURL.deletingLastPathComponent())
            #expect(files.allSatisfy { $0.hasPrefix("shared.store") })
        }
    }

    @Test func `changes that are only in the wal file are moved`() throws {
        try withPlaces { places in
            // An open container keeps its changes in the `-wal` file.
            let container = try ContainerFactory.open(ModelConfiguration(url: places.oldURL))
            let context = ModelContext(container)
            context.insert(Equipment(name: "C40", brand: "Comandante", type: EquipmentType.grinder.rawValue, notes: ""))
            try context.save()
            try #require(StoreFiles.existing(of: places.oldURL).contains { $0.lastPathComponent.hasSuffix("-wal") })

            try places.move.copyStore()

            let moved = try ContainerFactory.open(ModelConfiguration(url: places.newURL))
            #expect(try equipmentNames(in: moved) == ["C40"])
            withExtendedLifetime(container) {}
        }
    }

    @Test func `an old store with an earlier schema is moved and migrated`() throws {
        try withPlaces { places in
            try seedV5Store(at: places.oldURL, equipment: "C40")

            #expect(try equipmentNames(in: places.open()) == ["C40"])
            #expect(!StoreFiles.exists(places.oldURL))
        }
    }

    @Test func `a new install gets an empty store in the new place`() throws {
        try withPlaces { places in
            let names = try equipmentNames(in: places.open())
            #expect(names.isEmpty)
            #expect(StoreFiles.exists(places.newURL))
            #expect(!StoreFiles.exists(places.oldURL))
        }
    }

    @Test func `a store in the root of the app group is moved with its data and then deleted`() throws {
        try withPlaces { places in
            try seedStore(at: places.rootURL, equipment: "C40")

            #expect(try equipmentNames(in: places.open()) == ["C40"])
            #expect(StoreFiles.existing(of: places.rootURL).isEmpty)
            #expect(try equipmentNames(in: places.open()) == ["C40"])
        }
    }

    @Test func `with stores in both old places only the one in the app group is moved and deleted`() throws {
        try withPlaces { places in
            try seedStore(at: places.rootURL, equipment: "Latest")
            try seedStore(at: places.oldURL, equipment: "Other")

            #expect(try equipmentNames(in: places.open()) == ["Latest"])
            #expect(!StoreFiles.exists(places.rootURL))
            #expect(StoreFiles.exists(places.oldURL))
        }
    }

    @Test func `the place in the app group comes before the app's own folder`() throws {
        try withPlaces { places in
            let old = ContainerFactory.oldStoreURLs(inGroup: places.group)
            #expect(old == [places.rootURL, URL.applicationSupportDirectory.appending(path: "default.store")])
        }
    }

    // Xcode can't copy anything else from an app group on a device.
    @Test func `the store is in the library folder of the app group`() throws {
        try withPlaces { places in
            #expect(places.newURL.path().hasPrefix(places.group.appending(path: "Library/").path()))
        }
    }

    // MARK: - Interruptions and failures

    @Test func `an interrupted copy is started again`() throws {
        try withPlaces { places in
            try seedStore(at: places.oldURL, equipment: "C40")
            try FileManager.default.createDirectory(at: places.partial, withIntermediateDirectories: true)
            try Data("half".utf8).write(to: places.partial.appending(path: "shared.store"))

            #expect(try equipmentNames(in: places.open()) == ["C40"])
            #expect(try contents(of: places.newParent) == ["Store"])
        }
    }

    @Test func `an empty folder in the new place does not stop the move`() throws {
        try withPlaces { places in
            try seedStore(at: places.oldURL, equipment: "C40")
            try FileManager.default.createDirectory(
                at: places.newURL.deletingLastPathComponent(), withIntermediateDirectories: true
            )

            #expect(try equipmentNames(in: places.open()) == ["C40"])
        }
    }

    @Test func `old files that were not deleted after the move are deleted at the next launch`() throws {
        try withPlaces { places in
            try seedStore(at: places.oldURL, equipment: "C40")
            try places.move.copyStore()
            try #require(StoreFiles.exists(places.oldURL))

            #expect(try equipmentNames(in: places.open()) == ["C40"])
            #expect(!StoreFiles.exists(places.oldURL))
        }
    }

    @Test func `a store in the old place that appears after the move is neither used nor deleted`() throws {
        try withPlaces { places in
            try seedStore(at: places.oldURL, equipment: "C40")
            _ = try places.open()
            try seedStore(at: places.oldURL, equipment: "Later")

            #expect(try equipmentNames(in: places.open()) == ["C40"])
            #expect(StoreFiles.exists(places.oldURL))
        }
    }

    @Test func `the old store is kept when the move fails`() throws {
        try withPlaces { places in
            try seedStore(at: places.oldURL, equipment: "C40")
            // A folder without write permission makes the copy fail, like a full disk would.
            let group = places.group.appending(path: "Library").path(percentEncoded: false)
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: group)
            defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: group) }

            #expect {
                try places.open()
            } throws: { error in
                guard case StoreOpeningError.moveFailed = error else { return false }
                return true
            }

            #expect(!StoreFiles.exists(places.newURL))
            #expect(places.files.contains(places.oldURL))
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: group)
            #expect(try equipmentNames(in: places.open()) == ["C40"])
        }
    }

    @Test func `the old store is kept and can be exported when the migration after the move fails`() throws {
        try withPlaces { places in
            try seedV5Store(at: places.oldURL, equipment: "C40")

            #expect(throws: StoreOpeningError.self) { try places.open(migrationPlan: FailingMigrationPlan.self) }

            let names = places.files.map(\.lastPathComponent)
            #expect(names.contains("default.store"))
            #expect(names.contains("shared.store"))
            #expect(names.contains("before-migration.store"))
            #expect(try equipmentNames(in: places.open()) == ["C40"])
            #expect(!StoreFiles.exists(places.oldURL))
        }
    }

    @Test func `the copy from a migration that failed before the move comes along`() throws {
        try withPlaces { places in
            try seedV5Store(at: places.oldURL, equipment: "C40")
            #expect(throws: StoreOpeningError.self) {
                try ContainerFactory.open(ModelConfiguration(url: places.oldURL), migrationPlan: FailingMigrationPlan.self)
            }

            try places.move.copyStore()

            #expect(StoreFiles.exists(StoreBackup(storeURL: places.newURL).copyURL))
            // Files with the same name could replace each other when they are exported.
            let names = places.files.map(\.lastPathComponent)
            #expect(Set(names).count == names.count)

            _ = try places.open()
            #expect(try contents(of: places.oldURL.deletingLastPathComponent()) == [])
        }
    }
}
