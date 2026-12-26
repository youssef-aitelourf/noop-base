#!/bin/sh
# Builds NOOP and the Apple Health test data app, and installs them in the "Noop Essai" simulator.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
device=$(xcrun simctl list devices available -j | /usr/bin/python3 -c "
import json, sys
print(next((d['udid'] for l in json.load(sys.stdin)['devices'].values() for d in l if d['name'] == 'Noop Essai'), ''))")
if [ -z "$device" ]; then
    device=$(xcrun simctl create "Noop Essai" "iPhone 17 Pro")
    xcrun simctl bootstatus "$device" -b >/dev/null
    xcrun simctl spawn "$device" defaults write -g AppleLanguages -array fr-FR
    xcrun simctl spawn "$device" defaults write -g AppleLocale fr_FR
    xcrun simctl shutdown "$device"
fi
echo "$device" > build/e2e-device
xcrun simctl bootstatus "$device" -b >/dev/null
xcodegen -q
(cd Tests-E2E/HealthSeed && xcodegen -q)
lockf -k -t 600 /tmp/noop-xcodebuild.lock xcodebuild -project Strand.xcodeproj -scheme NOOPiOS \
    -destination "platform=iOS Simulator,id=$device" -derivedDataPath build/DD \
    -onlyUsePackageVersionsFromResolvedFile build >build/build.log 2>&1 || { grep error: build/build.log; exit 1; }
lockf -k -t 600 /tmp/noop-xcodebuild.lock xcodebuild -project Tests-E2E/HealthSeed/HealthSeed.xcodeproj \
    -scheme HealthSeed -destination "platform=iOS Simulator,id=$device" -derivedDataPath Tests-E2E/HealthSeed/build/DD \
    CODE_SIGN_IDENTITY=- build >build/seed.log 2>&1 || { grep error: build/seed.log; exit 1; }
xcrun simctl install "$device" Tests-E2E/HealthSeed/build/DD/Build/Products/Debug-iphonesimulator/HealthSeed.app
