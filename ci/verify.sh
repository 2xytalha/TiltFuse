#!/bin/bash
set -euo pipefail
source ci/toolchain.sh
plutil -lint Config/Info.plist TiltFuse/PrivacyInfo.xcprivacy
test -s TiltFuse.xcodeproj/xcshareddata/xcschemes/TiltFuse.xcscheme
xcodebuild -list -project TiltFuse.xcodeproj
xcrun --sdk macosx swiftc -swift-version 6 -warnings-as-errors -typecheck ci/Profile.swift
# The same Core/*.swift files also compile into the iOS application.
xcrun --sdk macosx swiftc -parse-as-library -swift-version 6 \
  -strict-concurrency=complete -warnings-as-errors -Onone \
  TiltFuse/Core/*.swift Tests/*.swift -o "$RUNNER_TEMP/CoreChecks"
"$RUNNER_TEMP/CoreChecks"
