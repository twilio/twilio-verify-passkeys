#!/bin/bash

# Reports whether the iOS version in gradle.properties is new, pending (release
# PR open) or released. Emits version and state to $GITHUB_OUTPUT.
#
# Usage: $0

set -euo pipefail

GITHUB_OUTPUT="${GITHUB_OUTPUT:-/dev/stdout}"

VERSION=$(ruby scripts/versioning/util/get_gradle_property.rb iosSdkVersionName)
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "❌ iosSdkVersionName '$VERSION' isn't an x.y.z version"
  exit 1
fi

STATE=$(ruby scripts/release/ios_release_api.rb state "$VERSION")
echo "iOS $VERSION: state=$STATE"

{
  echo "version=$VERSION"
  echo "state=$STATE"
} >> "$GITHUB_OUTPUT"
