"""Validate source, provisioned or signed entitlements without logging metadata."""
import plistlib
import sys
from pathlib import Path

BUNDLE = "com.talhaates.droprush"
CONTAINER = "iCloud." + BUNDLE


def require(condition, reason):
    if not condition:
        raise SystemExit("::error::" + reason)


def verify(entitlements, production=False):
    require(entitlements.get("com.apple.developer.game-center") is True, "Missing Game Center entitlement")
    require("CloudKit" in entitlements.get("com.apple.developer.icloud-services", ()), "Missing CloudKit service")
    require(entitlements.get("com.apple.developer.icloud-container-identifiers") == [CONTAINER],
            "Expected the private DropRush iCloud container")
    if production:
        require(entitlements.get("com.apple.developer.icloud-container-environment") == "Production",
                "A distribution build must use the production container")


def source():
    verify(plistlib.loads(Path("Config/GameCenter.entitlements").read_bytes()))
    manifest = plistlib.loads(Path("TiltFuse/PrivacyInfo.xcprivacy").read_bytes())
    reasons = {item["NSPrivacyAccessedAPIType"]: item["NSPrivacyAccessedAPITypeReasons"]
               for item in manifest["NSPrivacyAccessedAPITypes"]}
    require(manifest.get("NSPrivacyTracking") is False and not manifest.get("NSPrivacyTrackingDomains"),
            "Tracking must remain disabled")
    require("CA92.1" in reasons.get("NSPrivacyAccessedAPICategoryUserDefaults", ()), "Check preferences reason")
    require("35F9.1" in reasons.get("NSPrivacyAccessedAPICategorySystemBootTime", ()), "Check timing reason")
    info = plistlib.loads(Path("Config/Info.plist").read_bytes())
    require(info["CFBundleDisplayName"] == "DropRush!", "Unexpected product name")
    config = Path("Config/Base.xcconfig").read_text().splitlines()
    require(f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE}" in config, "Unexpected app identifier")
    require("TARGETED_DEVICE_FAMILY = 1,2" in config, "Expected iPhone and iPad support")
    require("MARKETING_VERSION = 1.4.2" in config, "Update the release checklist for this version")
    for path in Path("Config").glob("*.xcconfig"):
        require("UNSIGNED_PREVIEW" not in path.read_text(), "Preview flag must not be in a shared build configuration")
    require("UNSIGNED_PREVIEW" not in Path("TiltFuse.xcodeproj/project.pbxproj").read_text(),
            "Preview flag must not be in the app project")
    for path in (Path("ci/testflight.sh"), Path("ci/testflight-automatic.sh"),
                 Path(".github/workflows/testflight.yml")):
        require("UNSIGNED_PREVIEW" not in path.read_text(), "Preview flag must never reach TestFlight")


if __name__ == "__main__":
    if len(sys.argv) == 1:
        source()
    else:
        verify(plistlib.loads(Path(sys.argv[1]).read_bytes()), production="--production" in sys.argv)
    print("PASS DropRush identity and service entitlements")
