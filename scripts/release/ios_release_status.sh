#!/bin/bash

# Reports whether the iOS version in gradle.properties is already released, so
# the iOS release can be re-run, or started by an unrelated gradle.properties
# change, without publishing twice. The iOS SDK is released from the
# twilio-verify-passkeys-ios repo, so that is where the v<version> tag is
# looked up. Emits version and released (true/false) to $GITHUB_OUTPUT.
#
# Usage: $0

set -euo pipefail

GITHUB_OUTPUT="${GITHUB_OUTPUT:-/dev/stdout}"
IOS_REPO_URL="${IOS_REPO_URL:-https://github.com/twilio/twilio-verify-passkeys-ios.git}"

VERSION=$(ruby scripts/versioning/util/get_gradle_property.rb iosSdkVersionName)
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "❌ iosSdkVersionName '$VERSION' isn't an x.y.z version"
  exit 1
fi

RELEASED=false
if git ls-remote --exit-code --tags "$IOS_REPO_URL" "refs/tags/v$VERSION" > /dev/null 2>&1; then
  RELEASED=true
fi

echo "iOS $VERSION: released=$RELEASED"

{
  echo "version=$VERSION"
  echo "released=$RELEASED"
} >> "$GITHUB_OUTPUT"
