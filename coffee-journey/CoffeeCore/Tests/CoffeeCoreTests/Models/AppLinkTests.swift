//
//  AppLinkTests.swift
//  coffee-journey
//

import Foundation
import Testing
@testable import CoffeeCore


struct AppLinkTests {
    @Test func `a link can be read from its own URL`() {
        #expect(AppLink(AppLink.nextBrew.url) == .nextBrew)
    }

    @Test(arguments: ["coffee-journey://unknown", "coffee-journey://", "https://next-brew", "next-brew"])
    func `a URL that is no link is rejected`(_ string: String) throws {
        #expect(AppLink(try #require(URL(string: string))) == nil)
    }
}
