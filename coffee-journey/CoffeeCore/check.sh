#!/bin/sh
# Fails if the package uses the UI. The compiler does not notice an import of SwiftUI.
cd "$(dirname "$0")/Sources" || exit 1
failed=0

if grep -rnE '^[^/]*import (SwiftUI|UIKit)' .; then
    echo "error: the package must not import a UI framework"
    failed=1
fi

exit $failed
