#!/bin/bash
set -euo pipefail
source ci/toolchain.sh
umask 077

[[ "${GITHUB_REF:-}" == refs/heads/main && ( "${GITHUB_EVENT_NAME:-}" == workflow_dispatch || "${GITHUB_EVENT_NAME:-}" == push ) ]] || exit 1
for name in BUILD_NUMBER APP_BUNDLE_ID PRIVACY_POLICY_URL APPLE_TEAM_ID ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY_BASE64; do
  if [[ -z "${!name:-}" ]]; then
    echo "::error::Missing required secret, variable or input: $name"
    exit 1
  fi
done
[[ "$BUILD_NUMBER" =~ ^[1-9][0-9]{0,3}$ ]] || { echo "::error::Expected build 1–9999"; exit 1; }
[[ "$APPLE_TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || { echo "::error::Check APPLE_TEAM_ID"; exit 1; }
[[ "$ASC_KEY_ID" =~ ^[A-Za-z0-9]{10}$ && "$ASC_ISSUER_ID" =~ ^[A-Fa-f0-9-]{36}$ ]] || {
  echo "::error::Check App Store Connect team key ID and issuer ID"; exit 1;
}
configured_bundle="$(awk -F ' = ' '/^PRODUCT_BUNDLE_IDENTIFIER = / {print $2}' Config/Base.xcconfig)"
version="$(awk -F ' = ' '/^MARKETING_VERSION = / {print $2}' Config/Base.xcconfig)"
[[ "$APP_BUNDLE_ID" == "$configured_bundle" && "$APP_BUNDLE_ID" != com.example.* ]] || {
  echo "::error::APP_BUNDLE_ID must match the registered project identity"; exit 1;
}
[[ "$PRIVACY_POLICY_URL" == https://?* && "$PRIVACY_POLICY_URL" != *[[:space:]]* ]] || {
  echo "::error::Set PRIVACY_POLICY_URL to the public HTTPS privacy policy"; exit 1;
}

work="$(mktemp -d "$RUNNER_TEMP/droprush-auto.XXXXXX")"
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT TERM
key="$work/AuthKey_$ASC_KEY_ID.p8"
# Accept the original .p8 PEM, base64 of the entire file, or base64 PKCS#8 DER.
# Keep all credential data and OpenSSL parser diagnostics out of Actions logs.
python3 - "$key" <<'PY'
import base64
import binascii
import os
import subprocess
import sys

raw = os.environ["ASC_PRIVATE_KEY_BASE64"].strip().lstrip("\ufeff")
raw = raw.replace("\\r\\n", "\n").replace("\\n", "\n")
candidates = [raw.encode("utf-8")]
try:
    candidates.append(base64.b64decode("".join(raw.split()), validate=True))
except (ValueError, binascii.Error):
    pass

for candidate in candidates:
    for fmt in ("PEM", "DER"):
        result = subprocess.run(
            ["openssl", "pkey", "-inform", fmt, "-passin", "pass:", "-out", sys.argv[1]],
            input=candidate, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            check=False,
        )
        if result.returncode == 0:
            sys.exit(0)

sys.exit("::error::ASC_PRIVATE_KEY_BASE64 is not a valid private key. Paste the complete Apple AuthKey .p8 file, including BEGIN/END PRIVATE KEY, or its Base64 encoding.")
PY
unset ASC_PRIVATE_KEY_BASE64
openssl pkey -in "$key" -noout >/dev/null 2>&1
auth=(-allowProvisioningUpdates -authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
archive="$work/TiltFuse.xcarchive"
# Xcode manages signing assets and uses cloud distribution signing when needed.
# Never revoke existing Apple certificates or remove the Game Center entitlement.
xcodebuild "${project_args[@]}" -configuration Release -archivePath "$archive" \
  -derivedDataPath "$work/dd" "${auth[@]}" CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM="$APPLE_TEAM_ID" \
  PRODUCT_BUNDLE_IDENTIFIER="$APP_BUNDLE_ID" CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL" archive

app="$archive/Products/Applications/TiltFuse.app"
plist="$app/Info.plist"
test -s "$app/PrivacyInfo.xcprivacy"
# Check the actual signed archive before export or upload.
strings "$app/TiltFuse" > "$work/production-strings.txt"
if grep -Eq 'PreviewControls|previewUnlocked|Unlock all and apply|qa\.preview|exerciseSimulator|qa\.reopenMerge' "$work/production-strings.txt"; then
  echo "::error::Preview or simulator code in production archive"
  exit 1
fi
test -s "$app/embedded.mobileprovision"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" == "$APP_BUNDLE_ID" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist")" == "$BUILD_NUMBER" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" == "$version" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$plist")" == "DropRush!" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :DropRushPrivacyPolicyURL' "$plist")" == "$PRIVACY_POLICY_URL" ]]
codesign --verify --strict --verbose=2 "$app"
codesign -d --entitlements :- "$app" > "$work/signed-entitlements.plist"
python3 ci/check-capabilities.py "$work/signed-entitlements.plist"
python3 - "$work/ExportOptions.plist" <<'PY'
import os, plistlib, sys
with open(sys.argv[1], "wb") as f:
    plistlib.dump(dict(method="app-store-connect", destination="export", signingStyle="automatic",
                       teamID=os.environ["APPLE_TEAM_ID"], manageAppVersionAndBuildNumber=False,
                       iCloudContainerEnvironment="Production",
                       uploadSymbols=True), f)
PY
xcodebuild -exportArchive -archivePath "$archive" -exportPath "$work/export" \
  -exportOptionsPlist "$work/ExportOptions.plist" "${auth[@]}"
# Inspect the actual distribution signature, not the development archive.
ipas=("$work/export/"*.ipa)
[[ ${#ipas[@]} -eq 1 && -s "${ipas[0]}" ]] || { echo "::error::Expected exactly one IPA"; exit 1; }
ipa="${ipas[0]}"
ditto -x -k "$ipa" "$work/inspect"
app="$work/inspect/Payload/TiltFuse.app"
codesign --verify --strict --verbose=2 "$app"
codesign -d --entitlements :- "$app" > "$work/signed-entitlements.plist"
python3 ci/check-capabilities.py "$work/signed-entitlements.plist" --production
test -s "$app/PrivacyInfo.xcprivacy"
# Check the actual signed archive before export or upload.
strings "$app/TiltFuse" > "$work/production-strings.txt"
if grep -Eq 'PreviewControls|previewUnlocked|Unlock all and apply|qa\.preview|exerciseSimulator|qa\.reopenMerge' "$work/production-strings.txt"; then
  echo "::error::Preview or simulator code in production archive"
  exit 1
fi
plist="$app/Info.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" == "$APP_BUNDLE_ID" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist")" == "$BUILD_NUMBER" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" == "$version" ]]
export API_PRIVATE_KEYS_DIR="$work"
upload_auth=(--apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID")
xcrun altool --validate-app -f "$ipa" -t ios "${upload_auth[@]}"
if [[ "${APPLE_APP_ID:-}" =~ ^[0-9]+$ ]]; then
  if [[ -n "${ASC_PROVIDER_PUBLIC_ID:-}" ]]; then
    upload_auth+=(--asc-public-id "$ASC_PROVIDER_PUBLIC_ID")
  fi
  xcrun altool --upload-package "$ipa" -t ios "${upload_auth[@]}" \
    --apple-id "$APPLE_APP_ID" --bundle-id "$APP_BUNDLE_ID" \
    --bundle-short-version-string "$version" --bundle-version "$BUILD_NUMBER"
else
  xcrun altool --upload-app -f "$ipa" -t ios "${upload_auth[@]}"
fi
echo "Transfer complete for $version ($BUILD_NUMBER). Check processing in App Store Connect."
