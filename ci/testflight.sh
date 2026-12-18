#!/bin/bash
set -euo pipefail
source ci/toolchain.sh
umask 077
[[ "${GITHUB_EVENT_NAME:-}" == workflow_dispatch && "${GITHUB_REF:-}" == refs/heads/main ]] || exit 1
[[ "${BUILD_NUMBER:-}" =~ ^[1-9][0-9]{0,3}$ ]] || { echo "::error::Expected build 1–9999"; exit 1; }
[[ "${APPLE_TEAM_ID:-}" =~ ^[A-Z0-9]{10}$ ]] || { echo "::error::Check APPLE_TEAM_ID"; exit 1; }
[[ "${APPLE_APP_ID:-}" =~ ^[0-9]+$ ]] || { echo "::error::Check numeric APPLE_APP_ID"; exit 1; }
[[ "${APP_BUNDLE_ID:-}" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ && "${APP_BUNDLE_ID:-}" != com.example.* ]] || {
  echo "::error::Set the registered APP_BUNDLE_ID"
  exit 1
}
configured_bundle="$(awk -F ' = ' '/^PRODUCT_BUNDLE_IDENTIFIER = / {print $2}' Config/Base.xcconfig)"
[[ "$APP_BUNDLE_ID" == "$configured_bundle" ]] || {
  echo "::error::APP_BUNDLE_ID must match the permanent identity in Config/Base.xcconfig"
  exit 1
}
[[ "${PRIVACY_POLICY_URL:-}" == https://?* && "$PRIVACY_POLICY_URL" != *[[:space:]]* ]] || {
  echo "::error::Set PRIVACY_POLICY_URL to the public HTTPS privacy policy"
  exit 1
}
test -s TiltFuse/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json || {
  echo "::error::Add the finished AppIcon before the first signed build."
  exit 1
}
: "${DISTRIBUTION_P12_BASE64:?Missing P12}" "${P12_PASSWORD:?Missing P12 password}"
: "${APPSTORE_PROFILE_BASE64:?Missing distribution profile}" "${ASC_PRIVATE_KEY_BASE64:?Missing P8}"
[[ "${ASC_KEY_ID:-}" =~ ^[A-Za-z0-9]{10}$ && "${ASC_ISSUER_ID:-}" =~ ^[A-Fa-f0-9-]{36}$ ]] || {
  echo "::error::Check App Store Connect team key ID and issuer ID"
  exit 1
}
work="$(mktemp -d "$RUNNER_TEMP/tiltfuse-signed.XXXXXX")"
keychain="$work/build.keychain-db"
installed_profile=""
original_keychains=()
while IFS= read -r item; do
  [[ -z "$item" ]] || original_keychains+=("$item")
done < <(security list-keychains -d user | sed -E 's/^[[:space:]]*"//;s/"[[:space:]]*$//')
cleanup() {
  set +e
  if [[ -n "$installed_profile" ]]; then rm -f "$installed_profile"; fi
  if [[ ${#original_keychains[@]} -gt 0 ]]; then
    security list-keychains -d user -s "${original_keychains[@]}"
  fi
  security delete-keychain "$keychain" >/dev/null 2>&1
  rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
printf '%s' "$DISTRIBUTION_P12_BASE64" | base64 -D > "$work/dist.p12"
printf '%s' "$APPSTORE_PROFILE_BASE64" | base64 -D > "$work/app.mobileprovision"
mkdir "$work/keys"
printf '%s' "$ASC_PRIVATE_KEY_BASE64" | base64 -D > "$work/keys/AuthKey_$ASC_KEY_ID.p8"
unset DISTRIBUTION_P12_BASE64 APPSTORE_PROFILE_BASE64 ASC_PRIVATE_KEY_BASE64
password="$(openssl rand -hex 32)"
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$password" "$keychain"
security import "$work/dist.p12" -f pkcs12 -k "$keychain" -P "$P12_PASSWORD" -T /usr/bin/codesign -T /usr/bin/security
unset P12_PASSWORD
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
unset password
security list-keychains -d user -s "$keychain" "${original_keychains[@]}"
security find-identity -v -p codesigning "$keychain" | grep 'Apple Distribution:' >/dev/null || {
  echo "::error::P12 must include a valid Apple Distribution identity with private key"
  exit 1
}
security find-certificate -c 'Apple Distribution:' -p "$keychain" | openssl x509 -outform DER -out "$work/leaf.der"
security cms -D -i "$work/app.mobileprovision" > "$work/profile.plist"
options="$work/ExportOptions.plist"
xcrun --sdk macosx swift -swift-version 6 -warnings-as-errors ci/Profile.swift \
  "$APPLE_TEAM_ID" "$APP_BUNDLE_ID" "$work/profile.plist" "$work/leaf.der" "$options"
uuid="$(/usr/libexec/PlistBuddy -c 'Print :UUID' "$work/profile.plist")"
profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles"
target_profile="$profiles/$uuid.mobileprovision"
[[ ! -e "$target_profile" ]] || { echo "::error::Profile path already exists"; exit 1; }
installed_profile="$target_profile"
cp "$work/app.mobileprovision" "$installed_profile"
archive="$work/TiltFuse.xcarchive"
xcodebuild "${project_args[@]}" -configuration Release -archivePath "$archive" \
  -derivedDataPath "$work/dd" CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="$APPLE_TEAM_ID" \
  PRODUCT_BUNDLE_IDENTIFIER="$APP_BUNDLE_ID" CURRENT_PROJECT_VERSION="$BUILD_NUMBER" PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL" \
  ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon CODE_SIGN_IDENTITY='Apple Distribution' \
  PROVISIONING_PROFILE_SPECIFIER="$uuid" archive
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$options" -exportPath "$work/export"
ipas=("$work/export/"*.ipa)
[[ ${#ipas[@]} -eq 1 && -s "${ipas[0]}" ]] || { echo "::error::Expected exactly one IPA"; exit 1; }
ipa="${ipas[0]}"
ditto -x -k "$ipa" "$work/inspect"
app="$work/inspect/Payload/TiltFuse.app"
codesign --verify --strict --verbose=2 "$app"
codesign -d --entitlements :- "$app" > "$work/signed-entitlements.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.game-center' "$work/signed-entitlements.plist")" == true ]] || {
  echo "::error::Signed application is missing the Game Center entitlement"; exit 1;
}
test -s "$app/PrivacyInfo.xcprivacy"
test -s "$app/embedded.mobileprovision"
plist="$app/Info.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$plist")" == "DropRush!" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :DropRushPrivacyPolicyURL' "$plist")" == "$PRIVACY_POLICY_URL" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" == "$APP_BUNDLE_ID" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist")" == "$BUILD_NUMBER" ]]
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")"
export API_PRIVATE_KEYS_DIR="$work/keys"
auth=(--apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID")
xcrun altool --validate-app -f "$ipa" -t ios "${auth[@]}"
if [[ -n "${ASC_PROVIDER_PUBLIC_ID:-}" ]]; then
  auth+=(--asc-public-id "$ASC_PROVIDER_PUBLIC_ID")
fi
xcrun altool --upload-package "$ipa" -t ios "${auth[@]}" \
  --apple-id "$APPLE_APP_ID" --bundle-id "$APP_BUNDLE_ID" \
  --bundle-short-version-string "$version" --bundle-version "$BUILD_NUMBER"
echo "Transfer complete for $version ($BUILD_NUMBER). Check processing in App Store Connect."
