import AppKit

let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
let tile = NSBezierPath(roundedRect: NSRect(x: 62, y: 62, width: 900, height: 900), xRadius: 205, yRadius: 205)
NSGradient(starting: NSColor(srgbRed: 0.015, green: 0.15, blue: 0.39, alpha: 1),
           ending: NSColor(srgbRed: 0, green: 0.68, blue: 0.84, alpha: 1))!.draw(in: tile, angle: 72)
func symbol(_ name: String, _ frame: NSRect, _ color: NSColor) {
    let icon = NSImage(systemSymbolName: name, accessibilityDescription: nil)!
        .withSymbolConfiguration(.init(paletteColors: [color]))!
    icon.draw(in: frame)
}
symbol("envelope.fill", NSRect(x: 175, y: 230, width: 674, height: 482), .white)
NSColor(srgbRed: 0.03, green: 0.26, blue: 0.52, alpha: 1).setFill()
NSBezierPath(ovalIn: NSRect(x: 484, y: 483, width: 388, height: 388)).fill()
symbol("mappin", NSRect(x: 612, y: 540, width: 132, height: 274), .systemYellow)
image.unlockFocus()
let png = NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: "Assets/GeoTracker.png"))
