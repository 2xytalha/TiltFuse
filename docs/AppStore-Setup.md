# DropRush! 1.0.0 — Apple release checklist

The unsigned release is separate from Apple distribution. The Apple account owner must complete these steps. Do not commit certificates, API keys, provisioning profiles or secret values.

1. In [Apple Developer Identifiers](https://developer.apple.com/account/resources/identifiers/list), register an explicit App ID described as DropRush! with bundle ID `com.talhaates.droprush`. Enable Game Center. Do not enable unrelated capabilities.
2. In [App Store Connect](https://appstoreconnect.apple.com/apps), create an iOS app record using that ID, name DropRush! (if available), primary language English, SKU `DROPRUSH-IOS`. Copy the numeric Apple ID from App Information.
3. Configure the three leaderboard IDs and the daily UTC recurrence exactly as in [GameCenter-Setup.md](GameCenter-Setup.md). Add leaderboard metadata and screenshots/images if required by Apple's UI.
4. In [Profiles](https://developer.apple.com/account/resources/profiles/list), create an App Store Connect distribution profile using this new App ID and your existing valid Apple Distribution certificate. Download it. The certificate must have its matching private key in the existing P12.
5. In GitHub Settings → Environments → testflight, configure variables and secrets:

| Variable | Value |
| --- | --- |
| APP_BUNDLE_ID | com.talhaates.droprush |
| PRIVACY_POLICY_URL | Public HTTPS URL for the published privacy policy (not a private repository URL) |
| APPLE_TEAM_ID | Your 10-character Apple team ID |
| APPLE_APP_ID | The new app's numeric Apple ID |
| ASC_PROVIDER_PUBLIC_ID | Optional; only when provider selection is needed |

| Secret | Value |
| --- | --- |
| DISTRIBUTION_P12_BASE64 | Existing valid Apple Distribution P12, base64 |
| P12_PASSWORD | Matching P12 password |
| APPSTORE_PROFILE_BASE64 | New DropRush Game Center-enabled distribution profile, base64 |
| ASC_KEY_ID | Existing valid App Store Connect team API key ID |
| ASC_ISSUER_ID | Matching team issuer ID |
| ASC_PRIVATE_KEY_BASE64 | Corresponding P8, base64 |

Use a secure local base64 encoder and copy directly into GitHub Secrets. Do not post these values in chat or commit them.

6. Publish the supplied privacy policy first and set its public URL in the workflow variable. The signed build embeds it in About → Privacy policy → Read online; the unsigned build displays the bundled local policy only. Actions → DropRush! · Upload to TestFlight → Run workflow on main. Select build 40 only if it has not already been uploaded for 1.0.0; otherwise use the next unused number. The workflow validates the Apple profile, verifies the signed entitlement, archives, exports, validates and uploads. Do not repeat an upload until checking the result.
7. Wait until the build has processed in App Store Connect, then add it to a TestFlight internal group. Test the three modes and Game Center with a real signed build. External TestFlight distribution may need beta review.
8. Before final App Review, verify the [privacy policy](Privacy-Policy.md) public URL opens without authentication (the source repo may be private) and supply that same URL in App Privacy. Fill in Support URL, screenshots from actual iPhone gameplay, description, keywords, age-rating questionnaire, export compliance, availability and any applicable trader status. Verify privacy answers against actual data practices and Apple Game Center's notice. Choose the processed 1.0.0 build and submit when ready. Never consider the unsigned IPA proof of a successful Apple upload.

The project uses iOS 17+ and Apple native frameworks. Bundle migration from prior prototype IDs is not automatic.
