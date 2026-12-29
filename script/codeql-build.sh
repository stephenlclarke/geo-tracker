#!/usr/bin/env bash
# Trace product sources without executing a SwiftPM manifest under CodeQL.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/.build/codeql"
mkdir -p "$out"
cat >"$out/module.modulemap" <<MAP
module CityDB {
    header "$PWD/Sources/CityDB/include/CityDB.h"
    export *
}
MAP

xcrun clang -mmacosx-version-min=14.0 -I.build/maxmind/include -ISources/CityDB/include \
    -c Sources/CityDB/CityDB.c -o "$out/CityDB.o"
flags=(-swift-version 6 -target "$(uname -m)-apple-macosx14.0" -I "$out" -whole-module-optimization)
xcrun swiftc "${flags[@]}" -parse-as-library -module-name RouteCore -emit-module \
    -emit-module-path "$out/RouteCore.swiftmodule" -c Sources/RouteCore/*.swift -o "$out/RouteCore.o"
objects=("$out/CityDB.o" "$out/RouteCore.o" .build/maxmind/lib/libmaxminddb.a)
xcrun swiftc "${flags[@]}" -parse-as-library -module-name GeoTracker \
    Sources/GeoTracker/*.swift "${objects[@]}" -o "$out/GeoTracker"
xcrun swiftc "${flags[@]}" -application-extension -module-name TrackIt \
    Sources/TrackIt/*.swift "${objects[@]}" -Xlinker -e -Xlinker _NSExtensionMain -o "$out/TrackIt"
