#!/bin/bash
# Source this file from the repo root. The image default may point to another Xcode.
set -euo pipefail
: "${RUNNER_TEMP:?Run on a GitHub-hosted macOS runner}"
export DEVELOPER_DIR=/Applications/Xcode_26.3.app/Contents/Developer
if [[ ! -d "$DEVELOPER_DIR" ]]; then
  echo "::error::Xcode 26.3 is absent. Review the macos-15 image before changing the pin."
  exit 1
fi
version="$(xcodebuild -version)"
sdk="$(xcrun --sdk iphoneos --show-sdk-version)"
compiler="$(xcrun swiftc --version)"
printf '%s\n%s\niOS SDK %s\n' "$version" "$compiler" "$sdk"
[[ "$(printf '%s\n' "$version" | head -n 1)" == 'Xcode 26.3' ]] || exit 1
[[ "$sdk" == 26.2 ]] || { echo "::error::Expected iOS SDK 26.2"; exit 1; }
[[ "$compiler" == *'Swift version 6.2.'* ]] || { echo "::error::Recheck Swift version"; exit 1; }
project_args=(-project TiltFuse.xcodeproj -scheme TiltFuse -destination 'generic/platform=iOS' -sdk iphoneos)
