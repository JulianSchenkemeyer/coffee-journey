//
//  PresentableErrorTests.swift
//  CoffeeCoreTests
//

import Foundation
import Testing
@testable import CoffeeCore


struct PresentableErrorTests {

    @Test func localizedDescriptionOfAStoreOpeningErrorIsItsOwnText() {
        let copyFailed: any Error = StoreOpeningError.copyFailed(CocoaError(.fileWriteOutOfSpace))
        let openFailed: any Error = StoreOpeningError.openFailed(CocoaError(.fileReadCorruptFile), startedAt: .now)

        #expect(copyFailed.localizedDescription.hasPrefix("Your data needs an update, but it could not be copied"))
        #expect(openFailed.localizedDescription.hasPrefix("Your data is still on this iPhone."))
    }
}
