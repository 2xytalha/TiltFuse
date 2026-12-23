#!/bin/bash
set -euo pipefail
source ci/toolchain.sh
# Use a private simulator and a copy of the tracked files on an ephemeral runner.
work="$RUNNER_TEMP/DropRushSim"
mkdir -p "$work/src"
git archive HEAD | tar -x -C "$work/src"
cd "$work/src"
python3 - <<'PY'
from pathlib import Path
# Destination resolution precedes command-line build setting overrides.
config = Path('Config/Base.xcconfig')
config.write_text(config.read_text().replace('SUPPORTED_PLATFORMS = iphoneos', 'SUPPORTED_PLATFORMS = iphoneos iphonesimulator'))
path = Path('TiltFuse/App/GameRoot.swift')
source = path.read_text()
hook = '            .environment(\\.gameLanguage, language)'
assert source.count(hook) == 1
source = source.replace(hook, hook + '\n            .task { await exerciseSimulator() }')
# The runner has no Game Center, iCloud or notification identity.
source = source.replace('manager.gameCenter.start()', '// Offline simulator')
source = source.replace('manager.gameCenter.refresh()', '// Offline simulator')
path.write_text(source + '\n' + Path('ci/SimulatorExercise.swift').read_text())
PY
xcodebuild -project TiltFuse.xcodeproj -scheme TiltFuse -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  -derivedDataPath "$work/dd" -quiet build
app="$work/dd/Build/Products/Debug-iphonesimulator/TiltFuse.app"
test -s "$app/TiltFuse"
xcrun simctl list -j devices available > "$work/devices.json"
python3 - "$work/devices.json" > "$work/selected" <<'PY'
import json, sys
all_devices = json.load(open(sys.argv[1]))["devices"]
for family, preference in (("iPhone", "iPhone 16"), ("iPad", "iPad Pro 11")):
    choices = [(name, d) for name, entries in all_devices.items() for d in entries
               if ".iOS-" in name and d["name"].startswith(family) and d["isAvailable"]]
    assert choices, family + " simulator unavailable"
    runtime, device = max(choices, key=lambda t:(t[0],t[1]["name"].startswith(preference)))
    print(family, runtime, device["deviceTypeIdentifier"])
PY
bundle=com.talhaates.droprush
current=""
cleanup_simulator() {
  if [[ -n "$current" ]]; then
    xcrun simctl shutdown "$current" || true
    xcrun simctl delete "$current" || true
    current=""
  fi
}
trap cleanup_simulator EXIT
while read -r family runtime model <&3; do
  echo "$family · $model · $runtime"
  current="$(xcrun simctl create "DropRushChecks-$family" "$model" "$runtime")"
  xcrun simctl bootstatus "$current" -b
  xcrun simctl install "$current" "$app"
  xcrun simctl launch "$current" "$bundle"
  folder="$(xcrun simctl get_app_container "$current" "$bundle" data)/Documents"
  for attempt in {1..100}; do
    if grep -q '^PASS simulated' "$folder/checks.txt" 2>/dev/null; then break; fi
    sleep 1
  done
  mkdir -p "$RUNNER_TEMP/Previews/$family"
  cp "$folder"/*.png "$RUNNER_TEMP/Previews/$family/" || true
  cat "$folder/checks.txt" || true
  echo
  if ! grep -q '^PASS simulated' "$folder/checks.txt"; then
    xcrun simctl spawn "$current" log show --last 3m --style compact --predicate 'process == "TiltFuse"' | tail -50 || true
    exit 1
  fi
  cleanup_simulator
done 3< "$work/selected"
