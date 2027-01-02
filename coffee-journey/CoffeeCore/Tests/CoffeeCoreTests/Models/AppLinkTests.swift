//
//  AppLinkTests.swift
//  coffee-journey
//

import Foundation
import Testing
@testable import CoffeeCore


struct AppLinkTests {
    @Test(arguments: [
        AppLink.nextBrew,
        .coffee(roaster: "Kaffeemacher", name: "Apas"),
        .coffee(roaster: "Röster & Söhne", name: "50/50 + 100% Café? #1 = ☕️"),
        .equipment(name: "C40"),
        .equipment(name: "Mühle & 50/50 + 100%? #1 = ☕️"),
        .stats,
    ])
    func `a link can be read from its own URL`(_ link: AppLink) {
        #expect(AppLink(link.url) == link)
    }

    @Test(arguments: ["coffee-journey://unknown", "coffee-journey://", "https://next-brew", "next-brew",
                      "coffee-journey://coffee", "coffee-journey://coffee?name=Apas", "coffee-journey://coffee?roaster=Kaffeemacher",
                      "coffee-journey://equipment", "coffee-journey://equipment?brand=Comandante"])
    func `a URL that is no link is rejected`(_ string: String) throws {
        #expect(AppLink(try #require(URL(string: string))) == nil)
    }
}
