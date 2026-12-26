//
//  SchemaV6.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 08.11.26.
//

import Foundation
import SwiftData


/// Version 6 of the Coffee Journey schema.
///
/// Changes from V5:
/// - `Recipe` loses `name`; a recipe is identified by its brewer + grinder pair,
///   which is unique per coffee (duplicates are merged when migrating from V5)
public enum SchemaV6: VersionedSchema {
    public static var versionIdentifier: Schema.Version { .init(6, 0, 0) }

    public static var models: [any PersistentModel.Type] {
        [
            SchemaV6.Coffee.self,
            SchemaV6.Recipe.self,
            SchemaV6.Equipment.self,
            SchemaV6.Brew.self,
            SchemaV6.Refill.self,
            SchemaV6.MaintenanceTemplate.self,
            SchemaV6.MaintenanceTemplateStep.self,
            SchemaV6.MaintenanceInstance.self,
        ]
    }
    
    // Grinder-only settings; nil on every other equipment type.
    // Declared inside the schema version so a future change to its members
    // is a new SchemaV*, like any other model change.
    public struct GrinderOptions: Codable {
        public var isStepless: Bool
        public var startingPoint: Double

        public init(isStepless: Bool, startingPoint: Double) {
            self.isStepless = isStepless
            self.startingPoint = startingPoint
        }
    }
    
    @Model public final class Brew {
        public var coffee: Coffee?
        public var recipe: Recipe?
        
        public var date: Date
        public var beanAge: Int?
        public var amountCoffee: Double
        public var grindSetting: Double
        public var temperature: Int
        public var extractionTime: Int
        public var taste: Int
        public var clarity: Int?
        
        public var output: Double
        public var ratingString: String


        public init(date: Date, beanAge: Int?, amountCoffee: Double, grindSetting: Double, temperature: Int, extractionTime: Int, taste: Int, output: Double, rating: BrewRating, clarity: Int? = nil) {
            self.date = date
            self.beanAge = beanAge
            self.amountCoffee = amountCoffee
            self.grindSetting = grindSetting
            self.temperature = temperature
            self.extractionTime = extractionTime
            self.taste = taste
            self.clarity = clarity
            self.output = output
            self.ratingString = rating.rawValue
        }
    }
    
    @Model public final class Coffee {
        public var name: String
        public var roaster: String
        public var roastCategory: String
        
        public var lastRefill: Date
        @Relationship(deleteRule: .cascade, inverse: \Refill.coffee) public var refills: [Refill]
        @Relationship(deleteRule: .cascade, inverse: \Brew.coffee) public var brews: [Brew]
        @Relationship(deleteRule: .cascade, inverse: \Recipe.coffee) public var recipes: [Recipe]
        public var amountLeft: Double
        
        public var totalBrews: Int
        public var brewsSinceRefill: Int
        
        public var rating: Double
        public var notes: String
        
        
        public init(
            name: String,
            roaster: String,
            roastCategory: String,
            amount: Double,
            amountLeft: Double,
            lastRefill: Date,
            brews: [Brew],
            recipes: [Recipe],
            totalBrews: Int,
            brewsSinceRefill: Int,
            roastDate: Date,
            rating: Double,
            notes: String
        ) {
            self.name = name
            self.roaster = roaster
            self.roastCategory = roastCategory
            self.lastRefill = lastRefill
            self.amountLeft = amountLeft
            self.refills = [.init(amount: amount, roastDate: roastDate, date: .now)]
            self.brews = brews
            self.recipes = recipes
            self.totalBrews = totalBrews
            self.brewsSinceRefill = brewsSinceRefill
            self.rating = rating
            self.notes = notes
        }
    }
    
    @Model public final class Equipment {
        public var brewerRecipes: [Recipe]
        public var grinderRecipes: [Recipe]
        
        public var name: String
        public var brand: String
        public var typeDescription: String
        public var grinderOptions: GrinderOptions?

        @Relationship(deleteRule: .cascade, inverse: \MaintenanceTemplate.equipment) public var maintenanceTemplate: MaintenanceTemplate?
        
        public var notes: String
        public var maintenanceCounter: Int?
        public var lastMaintenance: Date?
        public var totalUses: Int?
        public var usesSinceLastMaintenance: Int?
        
        public init(name: String, brand: String, type: String, notes: String, grinderOptions: GrinderOptions? = nil) {
            self.name = name
            self.brand = brand
            self.typeDescription = type
            self.grinderOptions = grinderOptions
            self.notes = notes
            self.maintenanceCounter = 0
            self.totalUses = 0
            self.usesSinceLastMaintenance = 0
            self.brewerRecipes = []
            self.grinderRecipes = []
        }
    }
    
    @Model public final class Recipe {
        @Relationship(deleteRule: .nullify, inverse: \Brew.recipe) public var brews: [Brew] = []
        public var coffee: Coffee?
        
        @Relationship(deleteRule: .nullify, inverse: \Equipment.brewerRecipes) public var brewer: Equipment?
        @Relationship(deleteRule: .nullify, inverse: \Equipment.grinderRecipes) public var grinder: Equipment?
        
        public var lastUsed: Date?
        
        public var minTemperature: Int
        public var maxTemperature: Int
        
        public var minGrindSetting: Double
        public var maxGrindSetting: Double
        
        public var minExtractionTime: Int
        public var maxExtractionTime: Int
        
        public var minAmountBeans: Double
        public var maxAmountBeans: Double
        
        public var minOutput: Double
        public var maxOutput: Double
        
        public init(
            minTemperature: Int,
            maxTemperature: Int,
            minGrindSetting: Double,
            maxGrindSetting: Double,
            minExtractionTime: Int,
            maxExtractionTime: Int,
            minBeans: Double,
            maxBeans: Double,
            minOutput: Double,
            maxOutput: Double,
            brewer: Equipment? = nil,
            grinder: Equipment? = nil
        ) {
            self.brewer = brewer
            self.grinder = grinder
            self.minTemperature = minTemperature
            self.maxTemperature = maxTemperature
            self.minGrindSetting = minGrindSetting
            self.maxGrindSetting = maxGrindSetting
            self.minExtractionTime = minExtractionTime
            self.maxExtractionTime = maxExtractionTime
            self.minAmountBeans = minBeans
            self.maxAmountBeans = maxBeans
            self.minOutput = minOutput
            self.maxOutput = maxOutput
        }
    }
    
    @Model public final class Refill {
        public var coffee: Coffee?
        public var amount: Double
        public var roastDate: Date
        public var date: Date
        
        
        public init(amount: Double, roastDate: Date, date: Date) {
            self.amount = amount
            self.roastDate = roastDate
            self.date = date
        }
    }
    
    @Model public final class MaintenanceTemplate {
        public var title: String
        public var equipment: Equipment?
        
        @Relationship(deleteRule: .cascade, inverse: \MaintenanceTemplateStep.template) public var steps: [MaintenanceTemplateStep]
        // .nullify is intentional: completed maintenance history outlives template deletion.
        @Relationship(deleteRule: .nullify, inverse: \MaintenanceInstance.template) public var instances: [MaintenanceInstance]
        
        public init(title: String, equipment: Equipment?, steps: [MaintenanceTemplateStep]) {
            self.title = title
            self.equipment = equipment
            self.steps = steps
            self.instances = []
        }
    }
    
    @Model public final class MaintenanceTemplateStep {
        public var title: String
        public var notes: String
        public var sortOrder: Int
        
        public var template: MaintenanceTemplate?
        
        public init(title: String, notes: String, sortOrder: Int) {
            self.title = title
            self.notes = notes
            self.sortOrder = sortOrder
        }
    }
    
    @Model public final class MaintenanceInstance {
        // nil once the parent template has been deleted — completed maintenance
        // history outlives its template by design (see `MaintenanceTemplate.instances`).
        public var template: MaintenanceTemplate?
        public var completedAt: Date
        
        public var completedSteps: [String]
        public var uncompletedSteps: [String]
        
        
        public init(template: MaintenanceTemplate, completedAt: Date, completedSteps: [String], uncompletedSteps: [String]) {
            self.template = template
            self.completedAt = completedAt
            self.completedSteps = completedSteps
            self.uncompletedSteps = uncompletedSteps
        }
    }
}
