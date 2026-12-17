import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

let inset: CGFloat = 100
let tile = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.shadowBlurRadius = 28
shadow.shadowColor = color(0x000000, 0.45)
shadow.set()
color(0x0B0B0C).setFill()
tilePath.fill()
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.saveGraphicsState()
tilePath.addClip()
NSGradient(colors: [color(0x18181B), color(0x0B0B0C)])!.draw(in: tile, angle: -90)
NSGraphicsContext.restoreGraphicsState()

let rim = NSBezierPath(roundedRect: tile.insetBy(dx: 2, dy: 2), xRadius: 183, yRadius: 183)
rim.lineWidth = 4
color(0x303036).setStroke()
rim.stroke()

let body = NSRect(x: 232, y: 410, width: 520, height: 290)
let butterPath = NSBezierPath(roundedRect: body, xRadius: 70, yRadius: 70)
let drips: [(x: CGFloat, w: CGFloat, len: CGFloat)] = [(310, 70, 120), (430, 54, 70), (590, 80, 165), (690, 46, 60)]
for d in drips {
    let r = d.w / 2
    let p = NSBezierPath()
    p.move(to: NSPoint(x: d.x - r - 18, y: body.minY + 40))
    p.curve(to: NSPoint(x: d.x - r, y: body.minY - 10), controlPoint1: NSPoint(x: d.x - r - 4, y: body.minY + 30),
            controlPoint2: NSPoint(x: d.x - r, y: body.minY + 10))
    p.line(to: NSPoint(x: d.x - r, y: body.minY - d.len))
    p.appendArc(withCenter: NSPoint(x: d.x, y: body.minY - d.len), radius: r, startAngle: 180, endAngle: 360)
    p.line(to: NSPoint(x: d.x + r, y: body.minY - 10))
    p.curve(to: NSPoint(x: d.x + r + 18, y: body.minY + 40), controlPoint1: NSPoint(x: d.x + r, y: body.minY + 10),
            controlPoint2: NSPoint(x: d.x + r + 4, y: body.minY + 30))
    p.close()
    butterPath.append(p)
}
let nub = NSBezierPath(roundedRect: NSRect(x: body.maxX + 16, y: body.midY - 62, width: 42, height: 124), xRadius: 18, yRadius: 18)

let butterRect = NSRect(x: 232, y: 180, width: 620, height: 520)
for path in [butterPath, nub] {
    NSGraphicsContext.saveGraphicsState()
    path.addClip()
    NSGradient(colors: [color(0xFF8559), color(0xFF6B3D), color(0xF2562A)], atLocations: [0, 0.45, 1], colorSpace: .sRGB)!
        .draw(in: butterRect, angle: -90)
    NSGraphicsContext.restoreGraphicsState()
}

let bolt = NSBezierPath()
let cx = body.midX - 6, cy = body.midY - 6
bolt.move(to: NSPoint(x: cx + 34, y: cy + 112))
bolt.line(to: NSPoint(x: cx - 58, y: cy - 8))
bolt.line(to: NSPoint(x: cx + 4, y: cy - 8))
bolt.line(to: NSPoint(x: cx - 26, y: cy - 112))
bolt.line(to: NSPoint(x: cx + 66, y: cy + 18))
bolt.line(to: NSPoint(x: cx + 4, y: cy + 18))
bolt.close()
bolt.lineJoinStyle = .round
bolt.lineWidth = 8
color(0x1A0A04).setFill()
color(0x1A0A04).setStroke()
bolt.fill()
bolt.stroke()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("icon → \(out)")
