import RouteCore
import SwiftUI

struct SettingsView: View {
    @AppStorage("showMessageDetails") private var showDetails = true
    @AppStorage("showRouteMap") private var showMap = true

    var body: some View {
        Form {
            Section("GeoTracker window") {
                Toggle("Show message details", isOn: $showDetails)
                Toggle("Show route map", isOn: $showMap)
            }
            Section("Apple Mail") {
                Label("TrackIt", systemImage: "envelope")
                    .font(.headline)
                Text("Enable TrackIt in Mail → Settings → Extensions. Open a reply or forward, then click TrackIt in the toolbar.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .frame(width: 430, height: 295)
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
