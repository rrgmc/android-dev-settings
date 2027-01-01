#!/usr/bin/env bash
# Generates the Xcode project, builds the app for the simulator without a certificate, and runs the
# unit tests. CI runs this.
#
# SIMULATOR is the ID of a simulator to use. Without it, the script creates one and deletes it at the
# end. VERSION is the version of the app, such as 1.2.3. The output goes to the folder build.
set -euo pipefail
cd "$(dirname "$0")"
. ./version.sh

xcodegen generate --quiet

build() {
    xcodebuild "$@" -project KeepScreenOn.xcodeproj -scheme KeepScreenOn -derivedDataPath build/DerivedData \
        -quiet CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= "${version_settings[@]}"
}

build build-for-testing -destination 'generic/platform=iOS Simulator'

simulator=${SIMULATOR:-}
if [ -z "$simulator" ]; then
    simulator=$(xcrun simctl create "Keep Screen On tests" com.apple.CoreSimulator.SimDeviceType.iPhone-17)
    trap 'xcrun simctl shutdown "$simulator" 2> /dev/null || true; xcrun simctl delete "$simulator"' EXIT
    xcrun simctl bootstatus "$simulator" -b > /dev/null
fi
build test-without-building -destination "id=$simulator" -parallel-testing-enabled NO
echo "Built ios/build/DerivedData/Build/Products/Debug-iphonesimulator/KeepScreenOn.app"
