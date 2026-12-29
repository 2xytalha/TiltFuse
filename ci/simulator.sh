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
marker = '                    if next == .background {'
assert source.count(marker) == 1
source = source.replace(marker, marker + """
                        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                        if showingGame {
                            try! Data([1]).write(to: documents.appendingPathComponent("background.flag"))
                        }
""")
path.write_text(source + '\n' + Path('ci/SimulatorExercise.swift').read_text())
# Open the same collection component with a specific item focused for QA.
view = Path('TiltFuse/App/CollectionView.swift')
initial = '_focused = State(initialValue: .block(store.theme))'
assert view.read_text().count(initial) == 1
view.write_text(view.read_text().replace(initial, """
        let previewItems: [Cosmetic] = [.block(.hologram), .trail(.electric), .burst(.supernova), .field(.sakura), .music(.marimba), .sound(.wood)]
        _focused = State(initialValue: previewItems[UserDefaults.standard.integer(forKey: "qa.preview")])"""))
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
  switched=0
  mkdir -p "$RUNNER_TEMP/Previews/$family"
  for attempt in {1..140}; do
    if [[ "$switched" == 0 ]] && grep -q '^READY background' "$folder/checks.txt" 2>/dev/null; then
      xcrun simctl io "$current" screenshot "$RUNNER_TEMP/Previews/$family/playing.png"
      xcrun simctl launch "$current" com.apple.Preferences
      for wait_step in {1..60}; do
        if [[ -s "$folder/background.flag" ]]; then break; fi
        if [[ "$wait_step" == 25 ]]; then
          # Preferences may open without taking foreground on a busy simulator.
          # Try a different system app; still require a real background callback.
          xcrun simctl launch "$current" com.apple.mobilesafari || true
        fi
        sleep 1
      done
      if [[ ! -s "$folder/background.flag" ]]; then
        cp "$folder"/*.png "$RUNNER_TEMP/Previews/$family/" || true
        cat "$folder/checks.txt" || true
        xcrun simctl spawn "$current" log show --last 3m --style compact --predicate 'process == "TiltFuse"' | tail -50 || true
        echo "::error::Simulator did not deliver a background scene transition"
        exit 1
      fi
      xcrun simctl launch "$current" "$bundle"
      switched=1
    fi
    if grep -q '^PASS simulated' "$folder/checks.txt" 2>/dev/null; then break; fi
    sleep 1
  done
  cp "$folder"/*.png "$RUNNER_TEMP/Previews/$family/" || true
  cat "$folder/checks.txt" || true
  echo
  if ! grep -q '^PASS simulated' "$folder/checks.txt"; then
    xcrun simctl spawn "$current" log show --last 3m --style compact --predicate 'process == "TiltFuse"' | tail -50 || true
    exit 1
  fi
  [[ "$switched" == 1 ]]
  # A route change must show a different page, even if the previous page also rendered.
  if cmp -s "$folder/missions.png" "$folder/collection.png"; then
    echo "::error::The catalog and mission screenshots are identical"
    exit 1
  fi
  cleanup_simulator
done 3< "$work/selected"
