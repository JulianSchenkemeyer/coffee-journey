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
    /// The page of a piece of equipment. Names may not be unique, see `MachineCare.equipment(named:in:)`.
    case equipment(name: String)
    /// The Stats tab, with the time span that was selected there last.
    case stats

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
        case .equipment(let name):
            components.host = "equipment"
            components.queryItems = [URLQueryItem(name: "name", value: name)]
        case .stats:
            components.host = "stats"
        }
        return components.url!
    }

    /// `nil` if the URL isn't one of the links.
    public init?(_ url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        func value(_ name: String) -> String? {
            URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == name }?.value
        }

        switch url.host() {
        case "next-brew":
            self = .nextBrew
        case "coffee":
            guard let roaster = value("roaster"), let name = value("name") else { return nil }
            self = .coffee(roaster: roaster, name: name)
        case "equipment":
            guard let name = value("name") else { return nil }
            self = .equipment(name: name)
        case "stats":
            self = .stats
        default:
            return nil
        }
    }
}
