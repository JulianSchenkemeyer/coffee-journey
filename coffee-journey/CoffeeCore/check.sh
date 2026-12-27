#!/bin/sh
# Fails if the package uses the UI, or if the app could change a model of the current schema.
# The compiler notices neither an import of SwiftUI nor a public setter in a new schema version.
# `package(set)` is not allowed either: the release build crashes when a view queries such a property.
cd "$(dirname "$0")/Sources" || exit 1
failed=0

if grep -rnE '^[^/]*import (SwiftUI|UIKit)' .; then
    echo "error: the package must not import a UI framework"
    failed=1
fi

schema=$(ls CoffeeCore/Persistence/Schema/SchemaV*.swift | sort -V | tail -1)
[ -f "$schema" ] || { echo "error: no schema found"; exit 1; }
if grep -nE '^[^/]*public (package\(set\) )?var ' "$schema" | grep -v '{'; then
    echo "error: stored properties in $schema need 'public internal(set) var'"
    failed=1
fi

exit $failed
