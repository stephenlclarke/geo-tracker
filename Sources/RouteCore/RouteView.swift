import MapKit
import SwiftUI

public struct RouteView: View {
    private let message: MessageHeaders?
    private let hops: [Hop]
    private let empty: String
    private let missing: Bool
    private let attribution: URL?

    private let showDetails: Bool
    private let showMap: Bool

    public init(message: MessageHeaders?, empty: String, showDetails: Bool = true, showMap: Bool = true) {
        self.showDetails = showDetails
        self.showMap = showMap
        self.message = message
        self.empty = empty
        let bundle = Bundle.main
        attribution = (bundle.object(forInfoDictionaryKey: "GeoIPAttributionURL") as? String)
            .flatMap(URL.init(string:))
        let plugin = bundle.builtInPlugInsURL.flatMap { Bundle(url: $0.appendingPathComponent("TrackIt.appex")) }
        let database = (plugin ?? bundle).url(forResource: "city", withExtension: "mmdb")
        let networks = (plugin ?? bundle).url(forResource: "asn", withExtension: "mmdb")
        missing = database == nil
        hops = Route.hops(message?.received ?? [], database: database, networks: networks)
    }

    public var body: some View {
        VStack(spacing: 0) {
            if showDetails, let message {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 5) {
                    row("From", message.from)
                    row("To", message.to)
                    row("Subject", message.subject)
                    row("Sent", message.sent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18).padding(.vertical, 12)
                .background(.quaternary.opacity(0.5))
                Divider()
            }
            route
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        GridRow(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.secondary).gridColumnAlignment(.trailing)
            Text(verbatim: value.isEmpty ? "Unavailable" : value)
                .fontWeight(label == "Subject" ? .semibold : .regular)
                .lineLimit(1).truncationMode(.middle).textSelection(.enabled).help(value)
        }
    }

    @ViewBuilder private var route: some View {
        if let first = hops.first {
            VStack(alignment: .leading, spacing: 10) {
                summary(first: first)
                if missing { Text("Location database missing. Rebuild GeoTracker.").foregroundStyle(.red) }
                if showMap, hops.contains(where: { $0.place != nil }) {
                    routeMap.frame(minHeight: 130, idealHeight: 300, maxHeight: 300)
                        .layoutPriority(1)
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
                                    if let network = hop.network {
                                        Text(network.label).help(network.organisation)
                                    } else if let ip = hop.ip, publicAddress(ip) {
                                        Text("Network operator unknown").foregroundStyle(.secondary)
                                    }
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

    @ViewBuilder private func summary(first: Hop) -> some View {
        if let relay = hops.first(where: { $0.place != nil }) {
            HStack {
                Label("First mapped relay · Hop \(relay.id) of \(hops.count)", systemImage: "server.rack")
                Spacer()
                if let ip = relay.ip { Text(ip).monospaced().textSelection(.enabled) }
            }.font(.callout).foregroundStyle(.secondary)
            Text(relay.location).font(.title.bold()).lineLimit(2)
            if let network = relay.network {
                Text("Network operator: " + network.label).font(.callout).help(network.organisation)
            }
            Text(relay.id == 1
                 ? "This is an estimated server location. The sender may be elsewhere."
                 : "Earlier hops could not be mapped. This estimate is for the mail server only.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        } else {
            Label("No mapped relays", systemImage: "mappin.slash").font(.title2.bold())
            Text("First recorded hop: \(first.location)").foregroundStyle(.secondary)
        }
    }

    private var initialPosition: MapCameraPosition {
        let points = hops.compactMap { $0.place }.map { MKMapPoint($0.coordinate) }
        guard let first = points.first else { return .automatic }
        // Shared IP database coordinates are estimates, even when several relays coincide.
        if points.allSatisfy({ $0.distance(to: first) < 10_000 }) {
            return .region(MKCoordinateRegion(center: first.coordinate,
                                              latitudinalMeters: 40_000, longitudinalMeters: 40_000))
        }
        // Keep Pacific routes together when their endpoints straddle the date line.
        let width = MKMapRect.world.width
        let bounds = points.reduce(MKMapRect.null) { rect, point in
            rect.union(MKMapRect(x: point.x, y: point.y, width: 1, height: 1))
        }
        let wrapped = points.reduce(MKMapRect.null) { rect, point in
            let x = point.x < width / 2 ? point.x + width : point.x
            return rect.union(MKMapRect(x: x, y: point.y, width: 1, height: 1))
        }
        let area = wrapped.width < bounds.width ? wrapped : bounds
        return .rect(area.insetBy(dx: -max(5000, area.width * 0.22),
                                  dy: -max(5000, area.height * 0.55)))
    }

    private var routeMap: some View {
        Map(initialPosition: initialPosition) {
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
