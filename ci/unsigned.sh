#!/bin/bash
set -euo pipefail
source ci/toolchain.sh
work="$(mktemp -d "$RUNNER_TEMP/tiltfuse-unsigned.XXXXXX")"
for config in Debug Release; do
  log="$work/$config.log"
  xcodebuild "${project_args[@]}" -configuration "$config" \
    -derivedDataPath "$work/dd" 'OTHER_SWIFT_FLAGS=$(inherited) -DUNSIGNED_PREVIEW' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
    build 2>&1 | tee "$log"
  if grep -E '(^|[[:space:]])warning:' "$log" >/dev/null; then
    echo "::warning::Review $config build warnings. Swift and Clang warnings are errors."
  fi
done
app="$work/dd/Build/Products/Release-iphoneos/TiltFuse.app"
test -x "$app/TiltFuse"
strings "$app/TiltFuse" > "$work/symbols.txt"
grep -F "Unlock all and apply" "$work/symbols.txt" >/dev/null
for file in marimba.m4a orbit.m4a bubble.wav wood.wav; do cmp "TiltFuse/Resources/$file" "$app/$file"; done
test -s "$app/PrivacyInfo.xcprivacy"
test -s "$app/Assets.car"
expected_bundle="$(awk -F ' = ' '/^PRODUCT_BUNDLE_IDENTIFIER = / {print $2}' Config/Base.xcconfig)"
expected_version="$(awk -F ' = ' '/^MARKETING_VERSION = / {print $2}' Config/Base.xcconfig)"
expected_build="$(awk -F ' = ' '/^CURRENT_PROJECT_VERSION = / {print $2}' Config/Base.xcconfig)"
[[ -n "$expected_bundle" && -n "$expected_version" && -n "$expected_build" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")" == "$expected_bundle" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Info.plist")" == "$expected_version" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$app/Info.plist")" == "$expected_build" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$app/Info.plist")" == "DropRush!" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName' "$app/Info.plist")" == "AppIcon" ]]
test -s "$app/glass.wav"
cmp TiltFuse/Resources/glass.wav "$app/glass.wav"
for cue in combo whoosh; do
  cmp "TiltFuse/Resources/$cue.wav" "$app/$cue.wav"
done
test -s "$app/bgm-32s.m4a"
cmp TiltFuse/Resources/bgm-32s.m4a "$app/bgm-32s.m4a"
plutil -lint "$app/Info.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CADisableMinimumFrameDurationOnPhone' "$app/Info.plist")" == true ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleSupportedPlatforms:0' "$app/Info.plist")" == iPhoneOS ]]
xcrun lipo "$app/TiltFuse" -verify_arch arm64
test ! -e "$app/embedded.mobileprovision"
mkdir -p "$work/Payload" dist
ditto "$app" "$work/Payload/TiltFuse.app"
out="$PWD/dist/DropRush-unsigned.ipa"
(cd "$work" && /usr/bin/zip -qr -y "$out" Payload)
unzip -tq "$out"
(cd dist && shasum -a 256 DropRush-unsigned.ipa > DropRush-unsigned.ipa.sha256)
