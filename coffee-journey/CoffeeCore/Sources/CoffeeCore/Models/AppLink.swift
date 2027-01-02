//
//  AppLink.swift
//  coffee-journey
//

import Foundation


/// A screen that widgets can open in the app. Both targets use this type, so that they agree on the URLs.
public nonisolated enum AppLink: Equatable, Sendable {
    /// The brew form for the coffee that `NextBrew` finds. The link doesn't name the coffee.
    case nextBrew
    /// The page of a coffee. Roaster and name are unique together, and a decoded `PersistentIdentifier`
    /// may not equal the one in the store.
    case coffee(roaster: String, name: String)

    private static let scheme = "coffee-journey"

    public var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        switch self {
        case .nextBrew:
            components.host = "next-brew"
        case .coffee(let roaster, let name):
            components.host = "coffee"
            components.queryItems = [URLQueryItem(name: "roaster", value: roaster), URLQueryItem(name: "name", value: name)]
        }
        return components.url!
    }

    /// `nil` if the URL isn't one of the links.
    public init?(_ url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        switch url.host() {
        case "next-brew":
            self = .nextBrew
        case "coffee":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard let roaster = items.first(where: { $0.name == "roaster" })?.value,
                  let name = items.first(where: { $0.name == "name" })?.value else { return nil }
            self = .coffee(roaster: roaster, name: name)
        default:
            return nil
        }
    }
}
