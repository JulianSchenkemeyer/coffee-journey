//
//  CoffeeError.swift
//  coffee-journey
//
import Foundation


enum CoffeeError: PresentableError {

    case missingNameOrRoaster
    case duplicate
    case invalidAmount
    case invalidRating
    case roastedInFuture

    nonisolated var content: (title: String, description: String) {
        switch self {
        case .missingNameOrRoaster:
            return (title: "Name or roaster missing", description: "A coffee needs a name and a roaster.")
        case .duplicate:
            return (title: "Coffee already exists", description: "A coffee with this name and roaster already exists.")
        case .invalidAmount:
            return (title: "Amount not possible", description: "The amount is outside the possible range.")
        case .invalidRating:
            return (title: "Rating not possible", description: "The rating has to be between 0 and 5.")
        case .roastedInFuture:
            return (title: "Roast date not possible", description: "The roast date can't be in the future.")
        }
    }

    nonisolated var errorDescription: String? {
        content.description
    }
}
