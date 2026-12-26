#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source ./version.env
flags=(-swift-version 6 -file-prefix-map "$PWD"=. -debug-prefix-map "$PWD"=.)
out=build
if [[ "${1:-}" == "--distribution" ]]; then
  flags+=(-D DISTRIBUTION)
  out="${DISTRIBUTION_DIR:-build/distribution}"
elif [[ $# == 0 ]]; then
  flags+=(Tests/*Checks.swift)
else
  echo "Usage: ./build.sh [--distribution]" >&2
  exit 2
fi
app="$PWD/$out/DevIsland.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleExecutable</key><string>DevIsland</string>
<key>CFBundleName</key><string>DevIsland</string>
<key>CFBundleIdentifier</key><string>dev.devisland.mac</string>
<key>CFBundleVersion</key><string>$BUILD_NUMBER</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleLocalizations</key><array><string>tr</string><string>en</string><string>zh</string><string>hi</string><string>es</string><string>ar</string><string>fr</string><string>bn</string><string>pt</string><string>id</string><string>ur</string><string>ru</string></array>
<key>NSAppleEventsUsageDescription</key><string>DevIsland uses Automation to show track details and control playback in the music app you connect.</string>
<key>LSUIElement</key><true/>
<key>CFBundleIconFile</key><string>DevIsland</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
swiftc "${flags[@]}" -target arm64-apple-macos14.0 -O -j4 -import-objc-header Sources/Metrics.h Sources/*.swift -o "$app/Contents/MacOS/DevIsland"
bash scripts/icon.sh Resources/DevIsland.png "$app/Contents/Resources/DevIsland.icns"
cp Resources/Spotify_Primary_Logo_RGB_Green.png "$app/Contents/Resources/"
cp -R Resources/*.lproj "$app/Contents/Resources/"
codesign --force --sign - "$app"
