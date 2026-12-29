import AppKit

// Use a fixed pixel grid so a Retina display is not required on the build host.
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
                              bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                              isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let context = NSGraphicsContext(bitmapImageRep: bitmap)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
typealias Point = NSPoint

func colour(_ hex: Int) -> NSColor {
    func channel(_ shift: Int) -> CGFloat { CGFloat((hex >> shift) & 255) / 255 }
    return NSColor(srgbRed: channel(16), green: channel(8), blue: channel(0), alpha: 1)
}

func gradient(_ path: NSBezierPath, _ top: Int, _ bottom: Int) {
    NSGradient(starting: colour(bottom), ending: colour(top))!.draw(in: path, angle: 90)
}

func polygon(_ points: [Point]) -> NSBezierPath {
    let path = NSBezierPath()
    path.move(to: points[0])
    for point in points.dropFirst() { path.line(to: point) }
    path.close()
    return path
}

func shadow(_ offset: CGFloat, _ radius: CGFloat, draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let shade = NSShadow()
    shade.shadowColor = colour(0x011734).withAlphaComponent(0.38)
    shade.shadowBlurRadius = radius
    shade.shadowOffset = NSSize(width: 0, height: -offset)
    shade.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

let tile = NSBezierPath(roundedRect: NSRect(x: 72, y: 72, width: 880, height: 880),
                        xRadius: 198, yRadius: 198)
shadow(14, 28) { gradient(tile, 0x08bbcf, 0x073078) }
colour(0x81edff).withAlphaComponent(0.5).setStroke()
tile.lineWidth = 5
tile.stroke()

// A trail links the first relay to the destination pin.
let trail = NSBezierPath()
trail.move(to: Point(x: 224, y: 706))
trail.curve(to: Point(x: 665, y: 764), controlPoint1: Point(x: 305, y: 975),
            controlPoint2: Point(x: 471, y: 610))
trail.lineWidth = 24
trail.lineCapStyle = .round
trail.setLineDash([18, 43], count: 2, phase: 0)
NSColor.white.setStroke()
trail.stroke()
let start = NSBezierPath(ovalIn: NSRect(x: 187, y: 669, width: 74, height: 74))
start.lineWidth = 22
colour(0xffcf42).setFill()
start.fill()
start.stroke()

let envelope = NSBezierPath(roundedRect: NSRect(x: 174, y: 221, width: 676, height: 392),
                            xRadius: 65, yRadius: 65)
shadow(24, 32) { gradient(envelope, 0x77bff0, 0xecfcff) }
NSGraphicsContext.saveGraphicsState()
envelope.addClip()
gradient(polygon([Point(x: 130, y: 201), Point(x: 512, y: 483), Point(x: 894, y: 201)]),
         0xa7d4fa, 0xffffff)
let flap = NSBezierPath()
flap.move(to: Point(x: 130, y: 630))
flap.line(to: Point(x: 467, y: 395))
flap.curve(to: Point(x: 557, y: 395), controlPoint1: Point(x: 496, y: 375),
           controlPoint2: Point(x: 528, y: 375))
flap.line(to: Point(x: 894, y: 630))
flap.close()
shadow(16, 14) { gradient(flap, 0xffffff, 0xeaf8ff) }
NSGraphicsContext.restoreGraphicsState()

let pin = NSBezierPath()
pin.move(to: Point(x: 696, y: 432))
pin.curve(to: Point(x: 519, y: 693), controlPoint1: Point(x: 663, y: 469),
          controlPoint2: Point(x: 519, y: 589))
pin.appendArc(withCenter: Point(x: 696, y: 693), radius: 177, startAngle: 180,
              endAngle: 0, clockwise: true)
pin.curve(to: Point(x: 696, y: 432), controlPoint1: Point(x: 873, y: 589),
          controlPoint2: Point(x: 729, y: 469))
pin.close()
shadow(16, 18) { gradient(pin, 0xff8742, 0xf02b44) }
gradient(NSBezierPath(ovalIn: NSRect(x: 618, y: 615, width: 156, height: 156)), 0xffffff, 0xfff1dc)
NSGraphicsContext.restoreGraphicsState()
try bitmap.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "Assets/GeoTracker.png"))
