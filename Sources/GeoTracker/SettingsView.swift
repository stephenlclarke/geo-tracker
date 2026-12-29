import RouteCore
import SwiftUI

struct SettingsView: View {
    let onFollowChange: (Bool) -> Void
    @AppStorage(MailSelection.preference) private var follow = false
    @AppStorage("showMessageDetails") private var showDetails = true
    @AppStorage("showRouteMap") private var showMap = true

    var body: some View {
        Form {
            Section("GeoTracker window") {
                Toggle("Show message details", isOn: $showDetails)
                Toggle("Show route map", isOn: $showMap)
            }
            Section("Apple Mail") {
                Toggle("Follow Mail selection", isOn: $follow)
                    .onChange(of: follow) { _, enabled in onFollowChange(enabled) }
                Text("Reads the selected message’s headers when Mail is active and the GeoTracker window is visible.")
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Label("TrackIt", systemImage: "envelope")
                    .font(.headline)
                Text("Enable TrackIt in Mail → Settings → Extensions. Open a reply or forward, then click TrackIt in the toolbar.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .frame(width: 430, height: 410)
    }
}

struct MessageView: View {
    let message: MessageHeaders?
    let empty: String
    @AppStorage("showMessageDetails") private var showDetails = true
    @AppStorage("showRouteMap") private var showMap = true

    var body: some View {
        RouteView(message: message, empty: empty, showDetails: showDetails, showMap: showMap)
    }
}
