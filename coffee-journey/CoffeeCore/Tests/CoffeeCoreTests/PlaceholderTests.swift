import Testing
@testable import CoffeeCore


// Keeps the target buildable until the tests of the business logic move here.
struct PlaceholderTests {
    // Crashes unless the package uses the main actor as default isolation, as the app does.
    @Test func runsOnTheMainActorByDefault() {
        MainActor.assertIsolated()
    }
}
