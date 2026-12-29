#!/bin/bash
set -euo pipefail
source ci/toolchain.sh
python3 ci/check-capabilities.py
python3 ci/check-dashboard-contrast.py
python3 ci/check-puzzles.py
for script in ci/testflight-automatic.sh ci/testflight.sh ci/unsigned.sh; do bash -n "$script"; done
plutil -lint Config/Info.plist Config/GameCenter.entitlements TiltFuse/PrivacyInfo.xcprivacy
[[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.game-center' Config/GameCenter.entitlements)" == true ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :NSPrivacyAccessedAPITypes:1:NSPrivacyAccessedAPIType' TiltFuse/PrivacyInfo.xcprivacy)" == NSPrivacyAccessedAPICategorySystemBootTime ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :NSPrivacyAccessedAPITypes:1:NSPrivacyAccessedAPITypeReasons:0' TiltFuse/PrivacyInfo.xcprivacy)" == 35F9.1 ]]
echo "10f25af8bd35b4cf2f88087e2746356a0f65a7bab5c679d9333606f8537d5a9c  TiltFuse/Resources/glass.wav" | shasum -a 256 -c -
test -s TiltFuse.xcodeproj/xcshareddata/xcschemes/TiltFuse.xcscheme
xcodebuild -list -project TiltFuse.xcodeproj
xcrun --sdk macosx swiftc -swift-version 6 -warnings-as-errors -typecheck ci/Profile.swift
# The same Core/*.swift files also compile into the iOS application.
xcrun --sdk macosx swiftc -parse-as-library -swift-version 6 \
  -strict-concurrency=complete -warnings-as-errors -Onone \
  TiltFuse/Core/*.swift Tests/*.swift -o "$RUNNER_TEMP/CoreChecks"
"$RUNNER_TEMP/CoreChecks"
