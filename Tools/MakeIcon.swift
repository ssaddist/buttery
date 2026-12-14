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
let bgRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let bg = NSBezierPath(roundedRect: bgRect, xRadius: 185, yRadius: 185)
color(0x1B1610).setFill(); bg.fill()
color(0xF3E9D2, 0.16).setStroke()
let frame = NSBezierPath(roundedRect: bgRect.insetBy(dx: 30, dy: 30), xRadius: 155, yRadius: 155)
frame.lineWidth = 4
frame.stroke()

let body = NSRect(x: 222, y: 400, width: 540, height: 300)
let butterPath = NSBezierPath(roundedRect: body, xRadius: 62, yRadius: 62)
let drips: [(x: CGFloat, w: CGFloat, len: CGFloat)] = [(300, 70, 120), (420, 54, 70), (590, 80, 165), (690, 46, 60)]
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

color(0xD9BC74).setFill(); butterPath.fill(); nub.fill()

let bolt = NSBezierPath()
let cx = body.midX - 8, cy = body.midY - 6
bolt.move(to: NSPoint(x: cx + 34, y: cy + 112))
bolt.line(to: NSPoint(x: cx - 58, y: cy - 8))
bolt.line(to: NSPoint(x: cx + 4, y: cy - 8))
bolt.line(to: NSPoint(x: cx - 26, y: cy - 112))
bolt.line(to: NSPoint(x: cx + 66, y: cy + 18))
bolt.line(to: NSPoint(x: cx + 4, y: cy + 18))
bolt.close()
bolt.lineJoinStyle = .round
color(0x1B1610).setFill(); bolt.fill()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("icon → \(out)")
