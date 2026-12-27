import Foundation
import Testing
@testable import CoffeeCore

/// Rules the compiler does not check. The tests read the source files, which a Mac and a simulator can do, but a device can't.
@Suite(.enabled(if: FileManager.default.fileExists(atPath: #filePath)))
struct SourceRulesTests {
    private let sources = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Sources")

    @Test func packageImportsNoUIFramework() throws {
        let allowed: Set<Substring> = ["CoffeeCore", "CoreData", "Foundation", "OSLog", "SwiftData"]
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        try #require(!files.isEmpty)

        for file in files {
            let imports = try String(contentsOf: file, encoding: .utf8)
                .matches(of: /(?m)^[^\/\n]*\bimport\s+(?:(?:struct|class|enum|protocol|typealias|func|let|var)\s+)?(\w+)/)
            for match in imports {
                #expect(allowed.contains(match.1), "\(file.lastPathComponent)")
            }
        }
    }

    @Test func onlyThePackageCanChangeModels() throws {
        let schema = try #require(CoffeeJourneyMigrationPlan.schemas.last)
        let file = sources.appending(path: "CoffeeCore/Persistence/Schema/\(schema).swift")
        let properties = try String(contentsOf: file, encoding: .utf8)
            .split(separator: "\n")
            .filter { $0.contains(/^\s*(@.*\s)?public\b.*\bvar\s/) && !$0.contains(/\bstatic\b/) }
        try #require(!properties.isEmpty)

        for property in properties {
            #expect(property.contains("public internal(set) var "))
        }
    }
}
