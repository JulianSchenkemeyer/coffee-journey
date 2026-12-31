//
//  RefillRequest.swift
//  coffee-journey
//
import Foundation


/// The values for refilling a coffee. The use case adds the date of the refill.
public struct RefillRequest {
    let amount: Double
    let roastDate: Date
    /// Whether the new beans are added to the remaining ones. Otherwise they replace them.
    let keepsOldBeans: Bool

    public init(amount: Double, roastDate: Date, keepsOldBeans: Bool) {
        self.amount = amount
        self.roastDate = roastDate
        self.keepsOldBeans = keepsOldBeans
    }
}
