#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="$PWD/build/DevIsland.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>DevIsland</string>
<key>CFBundleName</key><string>DevIsland</string>
<key>CFBundleIdentifier</key><string>dev.devisland.mac</string>
<key>CFBundleVersion</key><string>18</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleLocalizations</key><array><string>tr</string><string>en</string><string>zh</string><string>hi</string><string>es</string><string>ar</string><string>fr</string><string>bn</string><string>pt</string><string>id</string><string>ur</string><string>ru</string></array>
<key>NSAppleEventsUsageDescription</key><string>DevIsland uses Automation to show track details and control playback in the music app you connect.</string>
<key>LSUIElement</key><true/>
<key>CFBundleIconFile</key><string>DevIsland</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
swiftc -swift-version 5 -target arm64-apple-macos14.0 -O -j4 -import-objc-header Sources/Metrics.h Sources/*.swift -o "$app/Contents/MacOS/DevIsland"
bash scripts/icon.sh Resources/DevIsland.png "$app/Contents/Resources/DevIsland.icns"
cp Resources/Spotify_Primary_Logo_RGB_Green.png "$app/Contents/Resources/"
codesign --force --sign - "$app"
