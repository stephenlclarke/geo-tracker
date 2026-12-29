<!-- markdownlint-disable MD013 MD033 -->

# GeoTracker

<p>
  <img align="left" hspace="20" src="Assets/GeoTracker.png" width="200" alt="GeoTracker envelope and map pin" />
  <a href="#requirements"><img alt="macOS 14+" src="https://img.shields.io/badge/apple-macOS%2014%2B-lightgrey?logo=apple&amp;logoColor=white" /></a>
  <a href="https://github.com/stephenlclarke/geo-tracker/actions/workflows/ci.yml?query=branch%3Amain"><img alt="CI on main" src="https://github.com/stephenlclarke/geo-tracker/actions/workflows/ci.yml/badge.svg?branch=main" /></a>
  <a href="Package.swift"><img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&amp;logoColor=white" /></a>
</p>

<p>
  <img alt="Repository visitors" src="https://visitor-badge.laobi.icu/badge?page_id=stephenlclarke.geo-tracker" />
</p>
<br clear="left" />

---

GeoTracker shows the mail servers recorded in a message's Received headers. It follows the Swift package, menu bar and app bundle structure of [Network Modes](https://github.com/stephenlclarke/NetworkModes).

## Use TrackIt

- **Inbox** — Select one message in Apple Mail. Click **TrackIt** in the Mac menu bar or the GeoTracker toolbar. Allow GeoTracker to automate Mail when macOS asks. If access is denied, check System Settings > Privacy & Security > Automation.
- **Reply or forward** — Open GeoTracker once, then enable **TrackIt** in Mail > Settings > Extensions. Click **TrackIt** in the compose toolbar. Mail requests access to all outgoing messages. The extension reads the [original message](https://developer.apple.com/documentation/mailkit/mecomposecontext/originalmessage) when you click its button. A new draft has no incoming route.
- **Saved message** — Click **Open .eml** in GeoTracker. This works without Mail access.
- **Reopen or quit** — Right-click TrackIt in the Mac menu bar.

MailKit provides a [compose handler](https://developer.apple.com/documentation/mailkit/mecomposesessionhandler). Its [incoming message handler](https://developer.apple.com/documentation/mailkit/memessageactionhandler) runs at download time. Apple provides no public extension point for a custom button on the inbox toolbar. You can customise GeoTracker's own toolbar.

## Read the route

The first row shows the oldest recorded sending server. Each row lists the source, receiving server, IP address and time where available. The map connects adjacent locations in header order. Dashed lines show the sequence of transfers. They cannot identify the physical network path.

Servers may hide an address or insert a private one. A provider relay, VPN or forged header can obscure the sender. Treat each location as an estimate for a server. The sender's physical location cannot be verified from these headers.

GeoTracker requests the selected message's headers on demand. If MailKit omits headers, the extension checks the first 512 KiB of the original message if available. Saved files use the same limit. Parsing stops at the first blank line. GeoTracker keeps no history and sends no headers to a lookup service. Apple Maps can request map data for the visible region.

## Requirements

Use macOS 14 or later, Xcode with Swift 6 and an Apple Development signing identity. Set SIGN_IDENTITY to choose another local identity. The first build needs internet access.

## Build and check

| Command | Result |
| --- | --- |
| `make dependencies` | Fetch and verify the database and build the static reader before opening Package.swift in Xcode |
| `make test` | Run the header and IP tests with coverage |
| `make icon` | Regenerate the shared app and README icon in Assets/GeoTracker.png |
| `make build` | Build and sign dist/GeoTracker.app with TrackIt.appex |
| `make run` | Launch the app |
| `make demo` | Show two synthetic hops without reading Mail |
| `BUILD_CONFIGURATION=release make verify` | Build, check both signatures, launch and check the process |

The Codex Run action uses [script/build_and_run.sh](script/build_and_run.sh). These builds are for local use. They are not notarised.

For a live check, use a message you control. Compare the route with Mail > View > Message > All Headers. Reply without sending, then compare the compose extension with the menu bar result. Check that a new draft shows no route.

## Data and licences

[IP Geolocation by DB-IP](https://db-ip.com) uses the December 2026 [IP to City Lite database](https://db-ip.com/db/download/ip-to-city-lite) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The build decompresses the database without changing its contents. To refresh it, update the download month and verified uncompressed SHA-256 in [dependencies.sh](script/dependencies.sh), then check the test locations.

The app links [libmaxminddb](https://github.com/maxmind/libmaxminddb) 1.14.1 statically. Its licence and notice are bundled in TrackIt.appex.
