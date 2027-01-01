#!/usr/bin/env bash
# Builds the app for real devices, without a signature, as build/dev-settings-v<version>-ios-unsigned.ipa.
# Whoever installs it signs it first. VERSION is the version of the app, such as 1.2.3.
set -euo pipefail
cd "$(dirname "$0")"
. ./version.sh

ipa=build/dev-settings-v$VERSION-ios-unsigned.ipa
rm -rf build/package "$ipa"
mkdir -p build/package/Payload

xcodegen generate --quiet
xcodebuild archive -project DevSettings.xcodeproj -scheme DevSettings -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData \
    -archivePath build/package/DevSettings.xcarchive -quiet \
    CODE_SIGNING_ALLOWED=NO DEVELOPMENT_TEAM= "${version_settings[@]}"

mv build/package/DevSettings.xcarchive/Products/Applications/DevSettings.app build/package/Payload/
(cd build/package && zip -qryX "../${ipa#build/}" Payload)
rm -rf build/package
echo "Built ios/$ipa"
