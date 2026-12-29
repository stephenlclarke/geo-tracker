// swift-tools-version: 6.0
import PackageDescription
import Foundation

let prefix = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path + "/.build/maxmind"

let package = Package(
    name: "GeoTracker",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CityDB", cSettings: [.unsafeFlags(["-I", prefix + "/include"])],
                linkerSettings: [.unsafeFlags([prefix + "/lib/libmaxminddb.a"])]),
        .target(name: "RouteCore", dependencies: ["CityDB"]),
        .executableTarget(name: "GeoTracker", dependencies: ["RouteCore"]),
        .executableTarget(name: "TrackIt", dependencies: ["RouteCore"],
                          swiftSettings: [.unsafeFlags(["-application-extension"])],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]),
        .testTarget(name: "RouteCoreTests", dependencies: ["RouteCore", "GeoTracker"])
    ]
)
