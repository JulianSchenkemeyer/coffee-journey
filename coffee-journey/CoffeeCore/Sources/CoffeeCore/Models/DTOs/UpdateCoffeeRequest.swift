//
//  UpdateCoffeeRequest.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 05.03.26.
//

import Foundation


public struct UpdateCoffeeRequest {
    public let name: String
    public let roaster: String
    public let roastCategory: RoastCategory
    public let rating: Double
    public let notes: String
}
