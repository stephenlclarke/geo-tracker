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
    let hops = Route.hops(MessageHeaders(text: input).received, database: database)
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
    #expect(MessageHeaders(text: "Subject: Received: Example\n folded").received.isEmpty)
}

@Test func unlocatedOriginIsNotReplacedByRelay() {
    let fields = ["from smtp.example (smtp.example [1.0.0.1]) by mail.example",
                  "from local ([192.168.0.1]) by smtp.example"]
    let hops = Route.hops(fields, database: database)
    #expect(hops.first?.place == nil)
    #expect(hops.last?.place?.name == "South Brisbane, AU")
    #expect(hops.last?.id == 2)
}

@Test func droppedMessageReadsOnlyItsOwnHeaders() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appendingPathComponent("Example.EML")
    try Data("Received: from original by relay\r\n\r\nReceived: from body".utf8).write(to: file)
    #expect(try MessageFile.headers(at: file).received == ["from original by relay"])
    let other = folder.appendingPathComponent("not-mail.txt")
    try FileManager.default.copyItem(at: file, to: other)
    #expect(throws: CocoaError.self) { try MessageFile.headers(at: other) }
    let directory = folder.appendingPathComponent("folder.eml")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    #expect(throws: CocoaError.self) { try MessageFile.headers(at: directory) }
}

@Test func messageDetails() {
    let message = MessageHeaders(text: """
    From: =?UTF-8?B?Sm9zw6k=?= <test@example.org>
    To: Alice <alice@example.net>,
      Sam <sam@example.net>
    sUbJeCt: =?UTF-8?Q?Delivery_=E2=80=93?=
      =?UTF-8?Q?_check?=
    Date: Tue, 29 Dec 2026 12:04:00 +0000

    Subject: body
    Received: body
    """)
    #expect(message.from == "José <test@example.org>")
    #expect(message.to == "Alice <alice@example.net>, Sam <sam@example.net>")
    #expect(message.subject == "Delivery – check")
    #expect(message.sent == "Tue, 29 Dec 2026 12:04:00 +0000")
    #expect(message.received.isEmpty)
}

@Test(arguments: ["=?bad-charset?q?test?=", "=?UTF-8?Q?=XY?=", "=?UTF-8?B?%?=", "=?UTF-8?Q?é?="])
func malformedHeaderRemainsReadable(_ value: String) {
    let message = MessageHeaders(["Subject": [value]])
    #expect(message.subject == value)
    #expect(message.sent.isEmpty)
}

@Test func differentMessagesCanShareARelayLocation() throws {
    func route(_ address: String) -> [Hop] {
        let message = MessageHeaders(text: """
        Received: by inbox.example
        Received: from outbound.example ([\(address)]) by mx.example
        Received: by internal.example
        Received: from submission.example by internal.example
        """)
        return Route.hops(message.received, database: database)
    }

    let first = try #require(route("159.183.162.1").first { $0.place != nil })
    let second = try #require(route("159.183.151.1").first { $0.place != nil })
    let third = try #require(route("8.8.8.8").first { $0.place != nil })
    #expect(first.id == 3)
    #expect(second.id == 3)
    #expect(first.ip != second.ip)
    #expect(first.place == second.place)
    #expect(second.place != third.place)
}

@Test func relayNetworksAreIndependentOfLocation() {
    let networks = database.deletingLastPathComponent().appendingPathComponent("asn.mmdb")
    let hops = Route.hops(["from [IPv6:2606:4700:4700::1111]", "from [159.183.162.1]",
                           "from [10.0.0.1]", "by hidden"], database: nil, networks: networks)
    #expect(hops.map(\.network?.number) == [nil, nil, 11377, 13335])
    #expect(hops[2].network?.label == "Twilio SendGrid · AS11377")
    #expect(hops[3].network?.label == "Cloudflare, Inc. · AS13335")
    #expect(Network.find("8.8.8.8", in: database) == nil)
    #expect(Network.find("8.8.8.8", in: networks.appendingPathComponent("missing")) == nil)
}
