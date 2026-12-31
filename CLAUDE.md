# Coffee Journey

iPhone app for logging coffee brews and dialing in recipes, built with SwiftUI and SwiftData. [docs/architecture.md](docs/architecture.md) describes how it is built.

## Architecture decisions

- Before any change beyond a small fix or visual tweak, read the table in `docs/decisions/README.md` and open every ADR that could apply.
- If the change introduces something no ADR covers, such as a new framework, dependency, data source or app target, point that out and ask whether it needs an ADR before building it.
- If a change contradicts an accepted ADR, stop and ask. Don't work around it.
- If a change is hard to reverse, affects several parts of the app or would make a future reader ask "why?", propose a new ADR on the same branch. Follow the steps in `docs/decisions/README.md`.
- Don't invent reasons or alternatives in an ADR. Ask for them, or write that they were not recorded.
- If a change alters how the app is built, update `docs/architecture.md`.

## Working rules

- After renaming, moving or deleting something, or changing its access level, search `docs/` for its name and correct what no longer holds. Leave finished plans and reviews as they are.
- Prove that a new test can fail: for each new rule or default, break the code once and check that a test notices. Then undo the break.
- Render every preview you touch and look at it once. Give it sample data and the surroundings it needs, such as a `NavigationStack`.
- Clean up entered values in the use case, not in the form. Trim text and round numbers there, for every stored value that is typed or set with a stepper.
- Name new tests with a raw identifier that says what is expected, such as ``@Test func `a blank name is rejected`()``. Don't add a display name to `@Test`, because that doesn't compile. Leave the names of existing tests as they are, unless you are asked to change them.
