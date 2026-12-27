//
//  PresentableError.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 06.03.26.
//
import Foundation


public nonisolated protocol PresentableError: LocalizedError {
    var content: (title: String, description: String) { get }
}

extension PresentableError {
    public nonisolated var errorDescription: String? { content.description }
}
