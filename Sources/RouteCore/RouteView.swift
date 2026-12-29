import MapKit
import SwiftUI

public struct RouteView: View {
    private let hops: [Hop]
    private let empty: String
    private let missing: Bool
    private let attribution: URL?

    public init(fields: [String], empty: String) {
        self.empty = empty
        let bundle = Bundle.main
        attribution = (bundle.object(forInfoDictionaryKey: "GeoIPAttributionURL") as? String)
            .flatMap(URL.init(string:))
        let plugin = bundle.builtInPlugInsURL.flatMap { Bundle(url: $0.appendingPathComponent("TrackIt.appex")) }
        let database = (plugin ?? bundle).url(forResource: "city", withExtension: "mmdb")
        missing = database == nil
        hops = Route.hops(fields, database: database)
    }

    public var body: some View {
        if let first = hops.first {
            VStack(alignment: .leading, spacing: 10) {
                Label("First recorded hop", systemImage: "envelope.badge")
                    .font(.headline).foregroundStyle(.secondary)
                Text(first.location).font(.title.bold())
                Text("IP locations are estimates. Headers can be forged and may hide the sender.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if missing { Text("Location database missing. Rebuild GeoTracker.").foregroundStyle(.red) }
                if hops.contains(where: { $0.place != nil }) {
                    routeMap.frame(minHeight: 110, idealHeight: 200, maxHeight: 300)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                HStack {
                    Text("Delivery route").font(.headline)
                    Spacer()
                    Text("\(hops.count) recorded").foregroundStyle(.secondary)
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(hops) { hop in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(hop.id)").font(.headline).foregroundStyle(.white)
                                    .frame(width: 26, height: 26).background(.blue, in: Circle())
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(hop.location).bold()
                                    Text(hop.source + (hop.receiver.map { " → " + $0 } ?? ""))
                                    if let ip = hop.ip { Text(ip).monospaced().foregroundStyle(.secondary) }
                                    if let time = hop.timestamp { Text(time).font(.caption).foregroundStyle(.secondary) }
                                }.textSelection(.enabled)
                            }
                            Divider()
                        }
                    }
                }.frame(minHeight: 105)
                if let attribution {
                    Link("IP Geolocation by DB-IP", destination: attribution).font(.caption)
                } else {
                    Text("IP Geolocation by DB-IP").font(.caption)
                }
            }.padding(18)
        } else {
            ContentUnavailableView("TrackIt", systemImage: "envelope.open", description: Text(empty))
        }
    }

    private var routeMap: some View {
        Map {
            ForEach(hops) { hop in
                if let place = hop.place {
                    Marker(place.name, monogram: Text("\(hop.id)"), coordinate: place.coordinate)
                    if hop.id > 1, let previous = hops[hop.id - 2].place {
                        MapPolyline(coordinates: [previous.coordinate, place.coordinate])
                            .stroke(.blue, style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
                    }
                }
            }
        }.mapStyle(.standard(pointsOfInterest: .excludingAll))
    }
}

private extension Place {
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}
