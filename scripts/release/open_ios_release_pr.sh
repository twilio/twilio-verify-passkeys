#!/bin/bash

# Uploads the XCFramework to a draft release in the iOS repo and opens a PR
# updating its Package.swift.
#
# Usage: $0

set -euo pipefail

: "${GH_USER_EMAIL:?Must set GH_USER_EMAIL}"
: "${GH_USER_NAME:?Must set GH_USER_NAME}"
: "${GH_API_TOKEN:?Must set GH_API_TOKEN}"

VERSION=$(ruby scripts/versioning/util/get_gradle_property.rb iosSdkVersionName)
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "❌ iosSdkVersionName '$VERSION' isn't an x.y.z version"
  exit 1
fi
BRANCH="release/v$VERSION"
ASSET="TwilioPasskeysAuthentication.xcframework.zip"
echo "Releasing iOS SDK version $VERSION"

if [ ! -f releaseFramework.zip ]; then
  echo "releaseFramework.zip not found in workspace"
  exit 1
fi
mv releaseFramework.zip "$ASSET"

CHECKSUM=$(sha256sum "$ASSET" | awk '{print $1}')
echo "Checksum: $CHECKSUM"

mkdir -p build
ruby scripts/versioning/generate_changelog.rb true > build/ios-release-notes.md
cat build/ios-release-notes.md

ruby scripts/release/ios_release_api.rb create-draft "$VERSION" build/ios-release-notes.md "$ASSET"

# Header scoped to the iOS repo URL, so the checkout's credentials stay untouched.
IOS_REPO_URL="https://github.com/twilio/twilio-verify-passkeys-ios.git"
AUTH_HEADER="AUTHORIZATION: basic $(printf 'x-access-token:%s' "$GH_API_TOKEN" | base64 | tr -d '\n')"
echo "::add-mask::${AUTH_HEADER#AUTHORIZATION: basic }"
export GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0="http.${IOS_REPO_URL}.extraheader"
export GIT_CONFIG_VALUE_0="$AUTH_HEADER"

git clone "$IOS_REPO_URL"
cd twilio-verify-passkeys-ios
git switch -c "$BRANCH"

sed -i "s|url: .*|url: \"https://github.com/twilio/twilio-verify-passkeys-ios/releases/download/v$VERSION/$ASSET\",|" Package.swift
sed -i "s|checksum: \".*\"|checksum: \"$CHECKSUM\"|" Package.swift
echo "Updated Package.swift:"
git diff Package.swift
if git diff --quiet Package.swift; then
  echo "❌ Package.swift didn't change"
  exit 1
fi

git config user.email "$GH_USER_EMAIL"
git config user.name "$GH_USER_NAME"
git add Package.swift
git commit -m "Update to version v$VERSION"
git push --force origin "$BRANCH"
cd ..

RUN_URL="${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-twilio/twilio-verify-passkeys}/actions/runs/${GITHUB_RUN_ID:-}"
{
  echo "Release **v$VERSION** of the iOS SDK, opened by the iOS Release workflow."
  echo
  echo "- Binary: \`$ASSET\`, attached to the draft release \`v$VERSION\`"
  echo "- Checksum: \`$CHECKSUM\`"
  echo
  echo "**Do not push to this branch**: the checksum matches the draft's asset, and a push drops approvals."
  echo "After merging, approve the \`finalize-ios\` job of [this run]($RUN_URL). It tags the merge commit and publishes the release."
  echo
  cat build/ios-release-notes.md
} > build/ios-pr-body.md

ruby scripts/release/ios_release_api.rb open-pr "$VERSION" "Release v$VERSION" build/ios-pr-body.md
