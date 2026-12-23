// A macOS CI helper only. No signing keys or decoded profiles enter the app target.
import Foundation

struct Profile: Decodable {
    let UUID: String
    let TeamIdentifier: [String]
    let ExpirationDate: Date
    let DeveloperCertificates: [Data]
    let ProvisionedDevices: [String]?
    let ProvisionsAllDevices: Bool?
    let Entitlements: Permissions

    struct Permissions: Decodable {
        let identifier: String
        let debuggable: Bool?
        let beta: Bool?
        let gameCenter: Bool?
        let containers: [String]?
        let services: [String]?

        enum CodingKeys: String, CodingKey {
            case identifier = "application-identifier"
            case debuggable = "get-task-allow"
            case beta = "beta-reports-active"
            case gameCenter = "com.apple.developer.game-center"
            case containers = "com.apple.developer.icloud-container-identifiers"
            case services = "com.apple.developer.icloud-services"
        }
    }
}

func fail(_ description: String) -> Never {
    print("::error::\(description)")
    exit(1)
}

let arguments = CommandLine.arguments
guard arguments.count == 6 else { fail("Expected team, bundle ID, profile, certificate and output file") }
let team = arguments[1]
let bundle = arguments[2]
do {
    let data = try Data(contentsOf: URL(fileURLWithPath: arguments[3]))
    let profile = try PropertyListDecoder().decode(Profile.self, from: data)
    let cert = try Data(contentsOf: URL(fileURLWithPath: arguments[4]))
    guard UUID(uuidString: profile.UUID) != nil else { fail("Invalid profile UUID") }
    guard profile.ExpirationDate > Date() else { fail("Expired provisioning profile") }
    guard profile.TeamIdentifier.contains(team) else { fail("Team ID mismatch") }
    let parts = profile.Entitlements.identifier.split(separator: ".", maxSplits: 1)
    guard parts.count == 2, String(parts[1]) == bundle else { fail("Bundle ID mismatch") }
    guard profile.ProvisionedDevices == nil, profile.ProvisionsAllDevices != true,
          profile.Entitlements.debuggable != true, profile.Entitlements.beta == true else {
        fail("Expected an App Store Connect distribution profile")
    }
    guard profile.Entitlements.gameCenter == true else {
        fail("Enable Game Center on the registered App ID and regenerate APPSTORE_PROFILE_BASE64")
    }
    guard profile.Entitlements.containers?.contains("iCloud." + bundle) == true,
          profile.Entitlements.services?.contains("CloudKit") == true else {
        fail("Assign the DropRush CloudKit container and refresh the manual profile")
    }
    guard profile.DeveloperCertificates.contains(cert) else { fail("P12 certificate absent from profile") }
    let options: [String: Any] = [
        "method": "app-store-connect",
        "destination": "export",
        "iCloudContainerEnvironment": "Production",
        "teamID": team,
        "signingStyle": "manual",
        "signingCertificate": "Apple Distribution",
        "provisioningProfiles": [bundle: profile.UUID],
        "manageAppVersionAndBuildNumber": false,
        "uploadSymbols": true
    ]
    let xml = try PropertyListSerialization.data(fromPropertyList: options, format: .xml, options: 0)
    try xml.write(to: URL(fileURLWithPath: arguments[5]), options: .atomic)
} catch {
    fail("Could not read distribution inputs or write ExportOptions.plist")
}
