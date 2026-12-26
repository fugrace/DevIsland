#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

app=build/DevIsland.app
codesign --verify --strict "$app"
plutil -lint "$app/Contents/Info.plist" Resources/DevIsland.entitlements
for lang in en tr zh hi es ar fr bn pt id ur ru; do
  plutil -lint "$app/Contents/Resources/$lang.lproj/InfoPlist.strings"
done
swiftc -swift-version 6 -target arm64-apple-macos14.0 -import-objc-header Sources/Metrics.h \
  Sources/Sampling.swift Tests/SamplingTests.swift -o build/SamplingTests
build/SamplingTests --live
"$app/Contents/MacOS/DevIsland" --check-shortcuts
if [[ "${1:-}" == "--panel" ]]; then
  for compact in YES NO; do
    "$app/Contents/MacOS/DevIsland" --test -compactPanel "$compact" -off.0 NO -off.1 NO \
      -off.2 NO -slot1 1 -panelShortcut NO -hover NO -alerts NO
  done
fi
