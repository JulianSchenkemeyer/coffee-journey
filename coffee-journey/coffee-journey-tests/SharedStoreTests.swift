import CoffeeCore
import Foundation
import Testing


/// The app opens its store when the tests start it. Without the entitlement for the app group it can't.
struct SharedStoreTests {
    @Test func `the store of the app is in the app group`() {
        #expect(ContainerFactory.storeFiles.contains { $0.lastPathComponent == "coffee-journey.store" })
    }
}
