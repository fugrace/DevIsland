#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source ./version.env
: "${SIGNING_IDENTITY:?Set SIGNING_IDENTITY to a Developer ID Application identity}"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to a saved notarytool keychain profile}"
if [[ "$SIGNING_IDENTITY" != "Developer ID Application: "* ]]; then
  echo "A Developer ID Application identity is required." >&2
  exit 1
fi

mkdir -p build
staging=$(mktemp -d build/package.XXXXXXXX)
app="$staging/DevIsland.app"
DISTRIBUTION_DIR="$staging" ./build.sh --distribution
codesign --force --options runtime --timestamp --entitlements Resources/DevIsland.entitlements \
  --sign "$SIGNING_IDENTITY" "$app"
codesign --verify --strict --deep "$app"
cd "$staging"
ditto -c -k --keepParent DevIsland.app submission.zip
xcrun notarytool submit submission.zip --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple DevIsland.app
xcrun stapler validate DevIsland.app
spctl --assess --type execute DevIsland.app

archive="DevIsland-$VERSION-$BUILD_NUMBER-arm64.zip"
ditto -c -k --keepParent DevIsland.app "$archive"
shasum -a 256 "$archive" > "$archive.sha256"
echo "Package and checksum are in $staging"
