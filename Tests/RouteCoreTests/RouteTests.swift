import Foundation
import Testing
@testable import RouteCore

private let database = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent(".build/city.mmdb")

@Test(arguments: ["\r\n", "\n", "\r"])
func deliveryOrder(newline: String) {
    let input = ["Subject: Example", "RECEIVED: from relay.example ([8.8.8.8])",
                 "\tby final.example; 10:05 UTC", "Received: from [IPv6:2001:4860:4860::8888]",
                 " by relay.example; 10:04 UTC", "", "Received: from forged.example"].joined(separator: newline)
    let hops = Route.hops(Route.received(in: input), database: database)
    #expect(hops.map(\.ip) == ["2001:4860:4860::8888", "8.8.8.8"])
    #expect(hops.first?.place != nil)
    #expect(hops.last?.receiver == "final.example")
    #expect(hops.first?.timestamp == "10:04 UTC")
    #expect(hops.last?.location == "Mountain View, US")
    #expect(hops.last?.place?.latitude == 37.422)
}

@Test(arguments: ["::1", "fe80::1", "fc00::a", "2001:db8::1", "10.4.5.6", "127.0.0.1",
                  "192.168.0.1", "172.31.0.1", "100.64.0.1", "169.254.0.2", "203.0.113.4",
                  "224.1.1.1", "not-an-address", "8.8.8.8\0bad"])
func nonPublic(ip: String) {
    #expect(!publicAddress(ip))
    #expect(Place.find(ip, in: database) == nil)
}

@Test func gapsStayVisible() {
    let hops = Route.hops(["by [8.8.8.8]", "from hidden by relay [1.1.1.1]",
                           "from machine (10.0.0.2) by internal", "", "from 1.0.0.1"], database: nil)
    #expect(hops.map(\.location) == ["Location unknown", "No source IP", "Private or reserved IP",
                                  "No source IP", "No source IP"])
    #expect(hops.first?.id == 1)
    #expect(hops.last?.source == "Unknown source")
    #expect(Place.find("1.0.0.1", in: database.appendingPathComponent("missing")) == nil)
    #expect(Route.received(in: "Subject: Received: Example\n folded").isEmpty)
}

@Test func unlocatedOriginIsNotReplacedByRelay() {
    let fields = ["from smtp.example (smtp.example [1.0.0.1]) by mail.example",
                  "from local ([192.168.0.1]) by smtp.example"]
    let hops = Route.hops(fields, database: database)
    #expect(hops.first?.place == nil)
    #expect(hops.last?.place?.name == "South Brisbane, AU")
    #expect(hops.last?.id == 2)
}
