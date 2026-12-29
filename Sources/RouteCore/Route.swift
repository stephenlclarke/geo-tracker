import CityDB
import Darwin
import Foundation

public struct Place: Hashable {
    public let name: String
    public let latitude: Double
    public let longitude: Double

    public static func find(_ ip: String, in file: URL) -> Place? {
        guard publicAddress(ip) else { return nil }
        var label = [CChar](repeating: 0, count: 256)
        var lat = 0.0
        var lon = 0.0
        guard lookupCity(file.path, ip, &label, label.count, &lat, &lon),
              abs(lat) <= 90, abs(lon) <= 180 else { return nil }
        return Place(name: label.withUnsafeBufferPointer { String(cString: $0.baseAddress!) },
                     latitude: lat, longitude: lon)
    }
}

private func addressBytes(_ ip: String) -> [UInt8]? {
    var bytes = [UInt8](repeating: 0, count: 16)
    guard !ip.utf8.contains(0) else { return nil }
    if inet_pton(AF_INET, ip, &bytes) == 1 { return Array(bytes.prefix(4)) }
    return inet_pton(AF_INET6, ip, &bytes) == 1 ? bytes : nil
}

func publicAddress(_ ip: String) -> Bool {
    guard let b = addressBytes(ip) else { return false }
    if b.count == 16 {
        return b[0] & 0xe0 == 0x20 && !b.starts(with: [0x20, 1, 0xd, 0xb8])
            && !b.starts(with: [0x20, 2]) && !b.starts(with: [0x3f, 0xff])
    }
    switch (b[0], b[1], b[2]) {
    case (0, _, _), (10, _, _), (100, 64...127, _), (127, _, _), (169, 254, _),
         (172, 16...31, _), (192, 168, _), (192, 0, 0), (192, 0, 2),
         (198, 18...19, _), (198, 51, 100), (203, 0, 113), (224..., _, _):
        return false
    default: return true
    }
}

public struct Network: Equatable {
    public let organisation: String
    public let number: UInt32

    public var label: String {
        let name = number == 11377 && organisation == "SendGrid, Inc." ? "Twilio SendGrid" : organisation
        return "\(name) · AS\(number)"
    }

    static func find(_ ip: String, in file: URL) -> Network? {
        guard publicAddress(ip) else { return nil }
        var name = [CChar](repeating: 0, count: 512)
        var number: UInt32 = 0
        guard lookupNetwork(file.path, ip, &name, name.count, &number) else { return nil }
        return Network(organisation: name.withUnsafeBufferPointer { String(cString: $0.baseAddress!) },
                       number: number)
    }
}

public struct Hop: Identifiable {
    public let id: Int
    public let source: String
    public let receiver: String?
    public let ip: String?
    public let network: Network?
    public let place: Place?
    public let timestamp: String?

    public var location: String {
        if let place { return place.name }
        guard let ip else { return "No source IP" }
        return publicAddress(ip) ? "Location unknown" : "Private or reserved IP"
    }
}

public enum Route {
    public static func hops(_ fields: [String], database: URL?, networks: URL? = nil) -> [Hop] {
        // Each accepting server prepends a field. Only inspect the peer before "by".
        fields.reversed().enumerated().map { index, field in
            let parts = field.split(separator: ";", maxSplits: 1, omittingEmptySubsequences: false)
            let words = (parts.first ?? "").split(whereSeparator: \.isWhitespace).map(String.init)
            let by = words.firstIndex { $0.lowercased() == "by" } ?? words.count
            let peer = words.prefix(by)
            let from = peer.firstIndex { $0.lowercased() == "from" }
            let sender = from.map { peer.dropFirst($0 + 1) } ?? peer[peer.endIndex...]
            let candidates = sender.flatMap { $0.components(separatedBy: CharacterSet(charactersIn: "[](),")) }
            let ip = candidates.lazy.map { $0.lowercased().hasPrefix("ipv6:") ? String($0.dropFirst(5)) : $0 }
                .first { addressBytes($0) != nil }
            let place: Place? = if let ip, let database {
                Place.find(ip, in: database)
            } else {
                nil
            }
            let network: Network? = if let ip, let networks {
                Network.find(ip, in: networks)
            } else {
                nil
            }
            return Hop(id: index + 1, source: sender.first ?? "Unknown source",
                       receiver: by + 1 < words.count ? words[by + 1] : nil,
                       ip: ip, network: network, place: place,
                       timestamp: parts.count == 2 ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines) : nil)
        }
    }
}
