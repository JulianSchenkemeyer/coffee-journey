# 0005: Define models in versioned schemas

- **Status:** Accepted
- **Date:** 2026-04-06 (written down on 2026-12-23)

## Context

The app is in use, currently by one person. Changes to the models had already cost the collected brew data twice, and it was about to happen a third time. Model changes needed a more robust approach that keeps existing data.

The first versioned schemas were added on 2026-03-21, but `SchemaV2` only listed the model classes that the app was using. Any later change to those classes would also have changed `SchemaV2`, so it would no longer have described the data stored on the device.

## Decision

- Each schema version contains its own copy of the model classes. A version that has been used with real data is not changed again.
- Every change to a stored property gets a new version and a stage in `CoffeeJourneyMigrationPlan`.
- The app uses typealiases such as `typealias Coffee = SchemaV6.Coffee`. Computed properties live in extensions on these.

## Alternatives considered

- **Copy only the models that changed:** SwiftData does not require a full copy in general. Relationships point to a specific class, though, so a changed model also needs new versions of the models connected to it. In this app, all models are connected.

## Consequences

- Existing data is kept when the models change, as long as each change follows the steps in the [architecture overview](../architecture.md#persistence).
- Custom migrations can use the old and new models side by side, as the recipe merge from `SchemaV5` to `SchemaV6` does.
- Most of the app does not need to know which version is current.
- Even a small change means copying all models and updating every typealias and `ContainerFactory`.
- Extensions apply only to the current version, so migrations cannot use them on older models.
- This protects against failed model changes, not against a lost device or a deleted app. For that, the full SQLite files are copied by hand from time to time. Entries from these copies are also added to the seed data in `PreviewContent/`.
- Old schema versions have to stay in the app. A backup can only be opened and migrated while the version it was made with still exists.
