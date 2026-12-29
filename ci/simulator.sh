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
source = source.replace(hook, hook + '\n            .task(id: introFinished) { if introFinished { await exerciseSimulator() } }')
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
# The pager retains @State. Drive the same focus state as the category buttons.
def inject(file, anchor, extra):
    path = Path('TiltFuse/App/' + file + '.swift')
    source = path.read_text()
    assert source.count(anchor) == 1
    path.write_text(source.replace(anchor, anchor + extra))

inject('CollectionView', 'struct CollectionView: View {', """
    @AppStorage("qa.preview") private var qaPreview = 0
""")
inject('CollectionView', '.onChange(of: page) { _, next in if pageActive { markViewed(next) } }', """
        .onChange(of: qaPreview, initial: true) { _, index in
            guard page == .themes else { return }
            let items: [Cosmetic] = [.block(.hologram), .trail(.electric), .burst(.supernova),
                                     .field(.sakura)]
            focused = items[index]
        }
        .onChange(of: focused, initial: true) { _, value in
            if page == .themes {
                UserDefaults.standard.set(CosmeticCategory.allCases.firstIndex(of: value.category), forKey: "qa.visible")
            }
        }
""")
inject('PuzzleView', 'struct PuzzleView: View {', """
    @AppStorage("qa.board") private var qaBoard = false
    @AppStorage("qa.play") private var qaPlay = 0
""")
inject('PuzzleView', '.onDisappear { resetAnimation() }', """
        .onChange(of: qaBoard) { _, visible in
            if visible { start(0) }
        }
        .onChange(of: qaPlay) { _, step in
            if step == 1 {
                pause()
                drop(1)
                precondition(game == Puzzle.levels[0] && paused)
                resume()
                drop(1)
                precondition(game.finished && !game.won)
            } else if step == 2 {
                start(0)
                drop(2)
                precondition(game.won)
            } else if step == 3 {
                precondition(chips.allSatisfy { $0.isEmpty } && animation == nil)
                back()
            } else if step == 4 {
                for i in 1..<8 { collection.solvePuzzle(i) }
                start(8)
                precondition(level == 8)
                drop(1)
            } else if step == 7 {
                drop(0)
            } else if step == 5 {
                precondition(animation == nil && !game.finished)
                drop(2)
                precondition(game.won && Puzzle.isHard(9))
            } else if step == 6 {
                precondition(animation == nil)
                back()
            }
            // Wait for the actual cascade on slow simulators before driving the next action.
            let cascade = animation
            Task { @MainActor in
                await cascade?.value
                UserDefaults.standard.set(step, forKey: "qa.chainSettled")
            }
        }
""")

inject('FitView', '.onAppear { slot = game.rack.firstIndex(where: { $0 != nil }) ?? 0 }', """
        .task {
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled else { return }
            precondition(boardFrame.width > 0)
            let unit = boardFrame.width/8
            let point = CGPoint(x: boardFrame.minX + unit, y: boardFrame.minY + unit)
            let lift = point.y - center(Drag(index: 0, point: point)).y
            precondition(lift >= unit * 1.38 + 26.99)
            let input = Drag(index: 0, point: CGPoint(x: point.x, y: point.y + lift))
            precondition(origin(input) == 0)
            let bottom = CGPoint(x: boardFrame.maxX - unit, y: boardFrame.maxY - unit + lift)
            precondition(origin(Drag(index: 0, point: bottom)) == 54)
            pause()
            commit(0, 0)
            precondition(paused && game.score == 0)
            resume()
            commit(0, 0)
            precondition(game.score == 3 && game.board[8] == .orange && game.rack[0] == nil)
        }
""")
# Render podium data only in this disposable, offline build.
inject('LeaderboardView', '                if !presented { modeChoices }', """
                if !presented {
                    ForEach(1...3, id: \\.self) { rank in
                        rankRow(RankingEntry(id: String(rank), rank: rank, name: "Pilot " + String(rank),
                                             score: Int64(4096 - rank * 240), isLocal: false), own: nil)
                    }
                }
""")
inject('MergeView', '.onAppear { best = max(best, game.score); audio.prepareChain(); save() }', """
        .task {
            if UserDefaults.standard.bool(forKey: "qa.reopenMerge") {
                precondition(game.score == 8 && game.board[0] == 4 && game.board[1] == 4)
                UserDefaults.standard.set(true, forKey: "qa.mergeRestored")
                return
            }
            precondition(controls == .both)
            controls = .buttons
            precondition(controls == .buttons)
            controls = .swipe
            precondition(controls == .swipe)
            controls = .both
            game = NumberMerge(seed: 7, board: [2,2,2,2] + Array(repeating: 0, count: 12))
            pause()
            move(.left)
            precondition(paused && game.score == 0)
            resume()
            move(.left)
            precondition(game.score == 8 && game.board[0] == 4 && game.board[1] == 4)
        }
""")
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
  xcrun simctl launch --stderr="$work/$family.stderr" "$current" "$bundle"
  folder="$(xcrun simctl get_app_container "$current" "$bundle" data)/Documents"
  switched=0
  mkdir -p "$RUNNER_TEMP/Previews/$family"
  for attempt in {1..300}; do
    if grep -Eq 'Precondition failed|Fatal error|Assertion failed' "$work/$family.stderr" 2>/dev/null; then
      tail -20 "$work/$family.stderr"
      break
    fi
    if [[ "$switched" == 0 ]] && grep -q '^READY background' "$folder/checks.txt" 2>/dev/null; then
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
  for pair in "games fit" "collection fields" "puzzles puzzle-board" "fit beat-pause" "puzzle-board chain-pause" "chain-win chain-warning" "games merge" "merge merge-pause"; do
    read -r a b <<< "$pair"
    test -s "$folder/$a.png" && test -s "$folder/$b.png" || exit 1
    if cmp -s "$folder/$a.png" "$folder/$b.png"; then exit 1; fi
  done
  cleanup_simulator
done 3< "$work/selected"
