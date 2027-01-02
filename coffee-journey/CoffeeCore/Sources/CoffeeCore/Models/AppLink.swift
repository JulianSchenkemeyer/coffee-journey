//
//  AppLink.swift
//  coffee-journey
//

import Foundation


/// A screen that widgets can open in the app. Both targets use this type, so that they agree on the URLs.
public nonisolated enum AppLink: Equatable, Sendable {
    /// The brew form for the coffee that `NextBrew` finds. The link doesn't name the coffee.
    case nextBrew

    private static let scheme = "coffee-journey"

    public var url: URL {
        switch self {
        case .nextBrew: URL(string: "\(Self.scheme)://next-brew")!
        }
    }

    /// `nil` if the URL isn't one of the links.
    public init?(_ url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        switch url.host() {
        case "next-brew": self = .nextBrew
        default: return nil
        }
    }
}
