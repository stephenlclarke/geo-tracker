<!-- markdownlint-disable MD013 MD033 -->

# GeoTracker

<p>
  <img align="left" hspace="20" src="Assets/GeoTracker.png" width="200" alt="GeoTracker envelope and map pin" />
  <a href="#requirements"><img alt="macOS 14+" src="https://img.shields.io/badge/apple-macOS%2014%2B-lightgrey?logo=apple&amp;logoColor=white" /></a>
  <a href="https://github.com/stephenlclarke/geo-tracker/actions/workflows/ci.yml?query=branch%3Amain"><img alt="CI on main" src="https://github.com/stephenlclarke/geo-tracker/actions/workflows/ci.yml/badge.svg?branch=main" /></a>
  <a href="https://github.com/stephenlclarke/geo-tracker/actions/workflows/codeql.yml?query=branch%3Amain"><img alt="CodeQL on main" src="https://github.com/stephenlclarke/geo-tracker/actions/workflows/codeql.yml/badge.svg?branch=main" /></a>
  <a href="Package.swift"><img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&amp;logoColor=white" /></a>
</p>

<p>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Quality Gate Status" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=alert_status" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Route core coverage" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=coverage" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Bugs" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=bugs" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Code Smells" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=code_smells" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Security Rating" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=security_rating" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Maintainability Rating" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=sqale_rating" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Duplicated Lines" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=duplicated_lines_density" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Lines of Code" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=ncloc" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Reliability Rating" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=reliability_rating" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Vulnerabilities" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=vulnerabilities" /></a>
  <a href="https://sonarcloud.io/summary/new_code?id=stephenlclarke_geo-tracker"><img alt="Technical Debt" src="https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_geo-tracker&amp;metric=sqale_index" /></a>
</p>

<p>
  <img alt="Repository visitors" src="https://visitor-badge.laobi.icu/badge?page_id=stephenlclarke.geo-tracker" />
</p>
<br clear="left" />

---

GeoTracker shows the mail servers recorded in a message's Received headers. It follows the Swift package, menu bar and app bundle structure of [Network Modes](https://github.com/stephenlclarke/NetworkModes).

## Use TrackIt

- **Inbox** — Select one message in Apple Mail. Click **TrackIt** in the Mac menu bar or the GeoTracker toolbar. Allow GeoTracker to automate Mail when macOS asks. If access is denied, check System Settings > Privacy & Security > Automation.
- **Follow Mail selection** — Press Command-comma in GeoTracker and enable **Follow Mail selection**. Keep the route window visible beside Mail. While Mail is active, GeoTracker checks the selection about once a second and reads the headers when you select a different message. It leaves keyboard focus in Mail. Close or minimise the route window to pause updates. This feature uses Mail Automation and is off by default.
- **Reply or forward** — Open GeoTracker once, then enable **TrackIt** in Mail > Settings > Extensions. Click **TrackIt** in the compose toolbar. Mail requests access to all outgoing messages. The extension reads the [original message](https://developer.apple.com/documentation/mailkit/mecomposecontext/originalmessage) when you click its button. A new draft has no incoming route.
- **Drag and drop** — Drag one message from Mail to the GeoTracker window or the TrackIt button in the toolbar or menu bar. You can also drop an email file on the Dock icon. GeoTracker reads the dropped message independently of Mail's selection. When Mail exports a temporary copy, GeoTracker removes it after reading the headers.
- **Saved message** — Click **Open .eml** in GeoTracker. This works without Mail access.
- **Settings** — Press Command-comma in GeoTracker to show or hide the message details and route map. These settings apply to the app window.
- **Switch back** — Use Command-Tab or click GeoTracker in the Dock to bring the route window forward without reading Mail again.
- **Reopen or quit** — Right-click TrackIt in the Mac menu bar.

MailKit provides a [compose handler](https://developer.apple.com/documentation/mailkit/mecomposesessionhandler). Its [incoming message handler](https://developer.apple.com/documentation/mailkit/memessageactionhandler) runs at download time. Apple provides no public extension point for a custom button on the inbox toolbar. You can customise GeoTracker's own toolbar.

## Read the route

The header shows From, To, Subject and the sent timestamp from the original message, even if it has no route. Hover over a long field to see its full value. The first route row shows the oldest recorded sending server. Each row lists the source, receiving server, IP address and time where available. The map connects adjacent locations in header order. Dashed lines show the sequence of transfers. They cannot identify the physical network path.

For each public IP, GeoTracker looks up the network operator and autonomous system number (ASN) locally. For example, Twilio SendGrid operates AS11377. The operator may differ from the registered IP owner and the sender. Private addresses and hops without an IP have no public operator to display.

The summary identifies the first relay with a location estimate and its hop number. Earlier hops remain in the list. Different IP addresses can share one estimated location, especially when senders use the same delivery service. For nearby relays, the map opens at city scale.

Servers may hide an address or insert a private one. A provider relay, VPN or forged header can obscure the sender. Treat each location as an estimate for a server. The sender's physical location cannot be verified from these headers.

GeoTracker requests the selected message's headers on demand or when you enable **Follow Mail selection**. If MailKit omits the date or route headers, the extension checks the first 512 KiB of the original message if available. Saved files use the same limit. Parsing stops at the first blank line. GeoTracker keeps no history and sends no headers to a lookup service. Apple Maps can request map data for the visible region.

## Requirements

Use macOS 14 or later, Xcode with Swift 6 and an Apple Development signing identity. Set SIGN_IDENTITY to choose another local identity. The first build needs internet access.

## Build and check

| Command | Result |
| --- | --- |
| `make dependencies` | Fetch and verify both databases and build the static reader before opening Package.swift in Xcode |
| `make test` | Run the header and IP tests with coverage |
| `make icon` | Regenerate the shared app and README icon in Assets/GeoTracker.png |
| `make build` | Build and sign dist/GeoTracker.app with TrackIt.appex |
| `make run` | Launch the app |
| `make demo` | Show two synthetic hops without reading Mail |
| `BUILD_CONFIGURATION=release make verify` | Build, check both signatures, launch and check the process |

The Codex Run action uses [script/build_and_run.sh](script/build_and_run.sh). These builds are for local use. They are not notarised.

For a live check, use a message you control. Compare the route with Mail > View > Message > All Headers. Reply without sending, then compare the compose extension with the menu bar result. Check that a new draft shows no route.

## Continuous integration

CI runs the tests and builds an ad hoc signed app. Pushes to main also check the [SonarQube Cloud project](https://sonarcloud.io/dashboard?id=stephenlclarke_geo-tracker) using the commit SHA as the version and the previous version as the new code baseline. The coverage badge measures the route parser and database lookup. The app, extension UI and build scripts require separate checks. CodeQL uses [direct compiler calls](script/codeql-build.sh) for all Swift and C product targets on macOS. CI separately builds the complete Swift package.

### Local GitHub Actions runner

Owner pushes and manual runs on main use a dedicated Apple Silicon Mac for CI and CodeQL. The runner labels are `self-hosted`, `macOS`, `ARM64` and `geo-tracker`. The two workflows share one runner, so their jobs run in sequence. If the Mac is asleep or offline, local jobs wait for it. Pull requests, forks, other actors and other branches use GitHub-hosted macOS runners. SonarQube Cloud receives analysis reports and GitHub receives CodeQL results.

The runner is a per-user launchd service in `~/.local/share/geo-tracker-runner`. Run `./svc.sh status`, `./svc.sh stop` or `./svc.sh start` from that directory. The Mac needs Xcode, Homebrew, Python 3 and SonarScanner. CI signs its test bundle ad hoc and leaves the installed GeoTracker process running.

When replacing the runner, use the repository's Settings > Actions > Runners instructions. Before starting the service, install a reviewed copy of [runner-guard.sh](script/runner-guard.sh) outside the checkout in the runner directory. Set `ACTIONS_RUNNER_HOOK_JOB_STARTED` in the runner's `.env` to the absolute path of that executable. Run `./script/test-runner-guard.sh` from the repository to check the allowed and rejected events. Update the installed copy separately if the policy changes.

Only run reviewed code on this Mac. The guard checks the repository, actor, event, branch and workflow before the steps start. Jobs run with the logged-in user's permissions. The runner is not a sandbox. See [GitHub's runner security guidance](https://docs.github.com/en/actions/reference/security/secure-use#hardening-for-self-hosted-runners).

## Data and licences

[IP Geolocation by DB-IP](https://db-ip.com) uses the December 2026 [IP to City Lite](https://db-ip.com/db/download/ip-to-city-lite) and [IP to ASN Lite](https://db-ip.com/db/download/ip-to-asn-lite) databases under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The build decompresses both databases without changing their contents. To refresh them, update the download month and verified uncompressed SHA-256 hashes in [dependencies.sh](script/dependencies.sh), then check the test locations and operators.

The app links [libmaxminddb](https://github.com/maxmind/libmaxminddb) 1.14.1 statically. Its licence and notice are bundled in TrackIt.appex.
