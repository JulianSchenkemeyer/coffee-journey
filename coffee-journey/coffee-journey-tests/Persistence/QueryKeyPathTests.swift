//
//  QueryKeyPathTests.swift
//  coffee-journey
//

// Not `@testable`: the tests have to see the models the way the views do.
import CoffeeCore
import SwiftData
import Testing


/// SwiftData finds the property of a query by comparing key paths. The ones the app creates have to
/// equal the ones the `@Model` macro created in the package. If they don't, debug builds still work,
/// but the release build crashes as soon as a view runs the query.
///
/// `SourceRulesTests` in the package checks that every property is `internal(set)`. This test shows that
/// `internal(set)` still works with a new compiler, so its list doesn't have to be complete.
struct QueryKeyPathTests {

    /// Properties the views filter and sort by.
    @Test func keyPathsOfTheAppEqualThoseOfTheModels() throws {
        try expectSameKeyPath("amountLeft", \Coffee.amountLeft)
        try expectSameKeyPath("lastRefill", \Coffee.lastRefill)
        try expectSameKeyPath("date", \Brew.date)
        try expectSameKeyPath("coffee", \Brew.coffee)
        try expectSameKeyPath("recipe", \Brew.recipe)
        try expectSameKeyPath("date", \Refill.date)
        try expectSameKeyPath("brews", \Recipe.brews)
        try expectSameKeyPath("maintenanceTemplate", \Equipment.maintenanceTemplate)
    }

    /// `PropertyMetadata` doesn't make its values public, so they are read through a mirror.
    private func expectSameKeyPath<Model: PersistentModel>(
        _ name: String,
        _ keyPath: PartialKeyPath<Model>,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let property = try #require(
            Model.schemaMetadata.map(Mirror.init(reflecting:)).first { $0.descendant("name") as? String == name },
            sourceLocation: sourceLocation
        )
        let modelKeyPath = try #require(property.descendant("keypath") as? AnyKeyPath, sourceLocation: sourceLocation)

        #expect(modelKeyPath == keyPath, "\(Model.self).\(name)", sourceLocation: sourceLocation)
    }
}
