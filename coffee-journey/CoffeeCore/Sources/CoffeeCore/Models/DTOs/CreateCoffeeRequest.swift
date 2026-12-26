//
//  CreateCoffeeRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 27.10.25.
//

import Foundation


public enum RoastCategory: String, Codable, CaseIterable {
    case light, medium, dark
}

public struct CreateCoffeeRequest {
    public let name: String
    public let roaster: String
    public let roastCategory: RoastCategory
    public let amount: Double
    public let roastDate: Date
    public let rating: Double
    public let notes: String
}
