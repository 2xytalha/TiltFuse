"""Numerical checks of the live dashboard palette (WCAG AA, normal text)."""
from pathlib import Path
import re

visuals = Path("TiltFuse/App/RushVisuals.swift").read_text()
menu = Path("TiltFuse/App/MenuViews.swift").read_text()
dashboard = menu.split("struct MainMenu: View", 1)[1].split("struct PlayOptions: View", 1)[0]


def color(name):
    match = re.search(
        rf"static let {name} = Color\(red: ([\d.]+), green: ([\d.]+), blue: ([\d.]+)\)",
        visuals,
    )
    assert match, f"Missing explicit palette color: {name}"
    return tuple(float(component) for component in match.groups())


def linear(component):
    return component / 12.92 if component <= 0.04045 else ((component + 0.055) / 1.055) ** 2.4


def luminance(rgb):
    return sum(weight * linear(component) for weight, component in zip((0.2126, 0.7152, 0.0722), rgb))


def contrast(first, second):
    light, dark = sorted((luminance(first), luminance(second)), reverse=True)
    return (light + 0.05) / (dark + 0.05)


white = (1, 1, 1)
canvas_blue = (0.73, 0.93, 1)
for name, surface in (("white", white), ("sky", color("sky")), ("rose", color("rose")),
                      ("cream", color("cream")), ("canvas blue", canvas_blue)):
    ratio = contrast(color("ink"), surface)
    assert ratio >= 4.5, f"Dashboard ink on {name}: {ratio:.2f}:1"
    print(f"Ink on {name}: {ratio:.2f}:1")

ratio = contrast(color("mutedInk"), white)
assert ratio >= 4.5, f"Secondary dashboard text on white: {ratio:.2f}:1"
print(f"Secondary ink on white: {ratio:.2f}:1")

# The old orange is exclusive to Blitz; Weekly keeps the current yellow/gold.
assert "static let blitzMenu = menuRamp(0xC54A06, 0xAB3606)" in visuals
assert "static let goldRamp = menuRamp(0xFFE05C, 0xFFB524)" in visuals
assert "case .blitz: TiltFuseColors.blitzMenu" in dashboard
assert "case .endless: TiltFuseColors.endlessMenu" in dashboard
assert "case .daily, .weekly: TiltFuseColors.dailyMenu" in dashboard
assert "ramp: TiltFuseColors.goldRamp" in Path("TiltFuse/App/WeeklyView.swift").read_text()
# The three game mode button faces carry white text. Each gradient
# decreases monotonically in all channels, so its brightest end is worst.
for name in ("endlessMenu", "blitzMenu", "dailyMenu"):
    ramp = re.search(rf"static let {name} = menuRamp\(0x(\w+), 0x(\w+)\)", visuals)
    assert ramp, name
    first, last = [tuple(v / 255 for v in bytes.fromhex(stop)) for stop in ramp.groups()]
    assert all(a >= b for a, b in zip(first, last)), name
    ratio = contrast(white, first)
    assert ratio >= 4.5, f"White on {name}: {ratio:.2f}:1"
    print(f"White on {name}: {ratio:.2f}:1")
assert contrast(white, color("ink")) >= 4.5
for component in ("ArcadeMode", "DashboardShortcut"):
    body = dashboard.split(f"struct {component}: View", 1)[1].split("\n}", 1)[0]
    assert ".foregroundStyle(Color.white)" in body
    assert not re.search(r"foregroundStyle\((?:Color\.)?(?:black|primary|TiltFuseColors.ink)\)", body)
# The five-slot dock deliberately uses dark ink on light solid faces.
dock = dashboard.split("struct LobbyDock: View", 1)[1].split("struct ProgressHubTabs: View", 1)[0]
assert "case collection, missions, play, rankings, career" in dock
assert "Text(title(item)" not in dock
assert ".accessibilityLabel(title(item))" in dock
assert ".accessibilityAddTraits(active ? .isSelected : [])" in dock
assert ".accessibilityIdentifier(item.identifier)" in dock
assert "colors: [.white, .white, Color(white: 0.95)]" in dock
assert ".strokeBorder(accent, lineWidth: 2)" in dock
assert "Capsule().fill(accent)" in dock
assert "shape.fill(TiltFuseColors.goldRamp)" in dock
assert "colors: [.white, TiltFuseColors.cream]" in dock
assert ".rotationEffect" not in dashboard.split("private var wordmark: some View", 1)[1].split("@ViewBuilder", 1)[0]
for name, surface in (("gold", color("gold")), ("gold ramp base", (1, 181/255, 36/255)),
                      ("iris", color("iris")), ("mint", color("mintWash"))):
    ratio = contrast(color("ink"), surface)
    assert ratio >= 4.5, f"Dock ink on {name}: {ratio:.2f}:1"
    print(f"Dock ink on {name}: {ratio:.2f}:1")
for asset in ("DockCollection", "DockMissions", "DockPlay", "DockRankings", "DockCareer"):
    assert f'"{asset}"' in dock
    assert (Path("TiltFuse/Resources/Assets.xcassets") / (asset + ".imageset") / (asset + ".png")).is_file()
assert "shape.fill(ramp)" in dashboard
print("PASS arcade menu text contrast, Blitz orange and independent weekly gold")

# All screen-level wallet values are scoped to their relevant page.
root = Path("TiltFuse/App/GameRoot.swift").read_text()
collection = Path("TiltFuse/App/CollectionView.swift").read_text()
assert "LobbyTopBar" not in root and "LobbyTopBar" not in menu
assert "page == .missions ? store.progress.stars : store.progress.balance" in collection
assert "missions.lifetimeStars" in collection and "collection.balance" in collection
assert "home.weekly.reminder" in menu and "if showingWeeklyPopup {" in root
assert "savedEndless != nil && endlessExpanded" in menu
assert "let side = optionsVisible ? min(originalSide, expandedFit) : originalSide" in menu
assert "hub.stats" in menu
assert "selectWeekly" not in menu
assert "achievementPageSize = 4" in Path("TiltFuse/App/CareerView.swift").read_text()
# Header/secondary button surfaces use a menu-specific translucent color
# layered over opaque white. Check the darkest possible color overlay.
for alpha in (0.16, 0.17):
    assert contrast(color("ink"), (1-alpha,)*3) >= 4.5
print("PASS compact wallet scope, event popup and light menu surfaces")
