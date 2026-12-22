#!/bin/bash

# Once the iOS release PR is merged, tags its merge commit, publishes the draft
# release and tags this repo <version>-ios.
#
# Usage: $0

set -euo pipefail

: "${GH_API_TOKEN:?Must set GH_API_TOKEN}"

VERSION=$(ruby scripts/versioning/util/get_gradle_property.rb iosSdkVersionName)
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "❌ iosSdkVersionName '$VERSION' isn't an x.y.z version"
  exit 1
fi

# The merge commit, not the PR head: they differ for squash and rebase merges.
SHA=$(ruby scripts/release/ios_release_api.rb merged-sha "$VERSION")
echo "Release PR merged as $SHA"

ruby scripts/release/ios_release_api.rb verify "$VERSION" "$SHA"
ruby scripts/release/ios_release_api.rb publish "$VERSION" "$SHA"

TAG="$VERSION-ios"
if git ls-remote --exit-code --tags origin "refs/tags/$TAG" > /dev/null; then
  echo "$TAG is already tagged"
else
  ./scripts/release/create_tag.sh "$TAG"
fi
