#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
configuration="${BUILD_CONFIGURATION:-debug}"
app="$PWD/dist/GeoTracker.app"
plugin="$app/Contents/PlugIns/TrackIt.appex"
identity="${SIGN_IDENTITY:-Apple Development}"
mode="${1:---run}"

./script/dependencies.sh
swift build -c "$configuration"
bin="$(swift build -c "$configuration" --show-bin-path)"
# CI shares the Mac with the installed app. Packaging must leave it running.
if [[ "$mode" != --build ]]; then
    pkill -x GeoTracker || true
fi
mkdir -p .build/AppIcon.iconset
for size in 16 32 128 256 512; do
    double=$((size * 2))
    sips -z "$size" "$size" Assets/GeoTracker.png --out ".build/AppIcon.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$double" "$double" Assets/GeoTracker.png --out ".build/AppIcon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns .build/AppIcon.iconset -o .build/AppIcon.icns
package() {
    local name="$1" target="$2"
    mkdir -p "$target/Contents/"{MacOS,Resources}
    cp "$bin/$name" "$target/Contents/MacOS/$name"
    cp "Assets/$name.plist" "$target/Contents/Info.plist"
    cp .build/AppIcon.icns "$target/Contents/Resources/"
    codesign --force --options runtime --timestamp=none --sign "$identity" \
        --entitlements "Assets/$name.entitlements" "$target"
}
mkdir -p "$plugin/Contents/Resources"
cp .build/{city,asn}.mmdb .build/maxmind/{NOTICE,LICENSE} "$plugin/Contents/Resources/"
package TrackIt "$plugin"
package GeoTracker "$app"
codesign --verify --deep --strict --verbose=2 "$app"
case "$mode" in
    --build) exit 0 ;;
    --debug) exec lldb "$app/Contents/MacOS/GeoTracker" ;;
    --demo) open -n "$app" --args --demo ;;
    --run|--verify|--logs|--telemetry) open -n "$app" ;;
    *) echo "Unexpected option: $mode" >&2; exit 2 ;;
esac
case "$mode" in
    --verify) sleep 2; pgrep -x GeoTracker ;;
    --logs|--telemetry) exec /usr/bin/log stream --level info --predicate 'process == "GeoTracker" OR process == "TrackIt"' ;;
    *) exit 0 ;;
esac
