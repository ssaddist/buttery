import AppKit

let width: CGFloat = 660
let height: CGFloat = 400
let scale = CommandLine.arguments.count > 2 ? CGFloat(Double(CommandLine.arguments[2]) ?? 1) : 1
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "background.png"

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: width, height: height)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func top(_ y: CGFloat) -> CGFloat { height - y }

color(0x0B0B0C).setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()

NSGradient(colors: [color(0xFF6B3D, 0.10), .clear])!
    .draw(fromCenter: NSPoint(x: width / 2, y: top(20)), radius: 0,
          toCenter: NSPoint(x: width / 2, y: top(20)), radius: 300, options: [])

let card = NSBezierPath(roundedRect: NSRect(x: 50, y: top(300), width: width - 100, height: 200), xRadius: 20, yRadius: 20)
color(0xF4F3EF).setFill()
card.fill()

let arrow = NSBezierPath()
arrow.lineWidth = 3
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
let y = top(190)
arrow.move(to: NSPoint(x: 305, y: y))
arrow.line(to: NSPoint(x: 355, y: y))
arrow.move(to: NSPoint(x: 342, y: y + 11))
arrow.line(to: NSPoint(x: 355, y: y))
arrow.line(to: NSPoint(x: 342, y: y - 11))
color(0xFF6B3D).setStroke()
arrow.stroke()

let para = NSMutableParagraphStyle()
para.alignment = .center
let title: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 20, weight: .semibold),
    .foregroundColor: color(0xF4F3EF),
    .paragraphStyle: para,
]
let hint: [NSAttributedString.Key: Any] = [
    .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular),
    .foregroundColor: color(0x85858E),
    .paragraphStyle: para,
]
("Buttery" as NSString).draw(in: NSRect(x: 0, y: top(64), width: width, height: 30), withAttributes: title)
("Drag Buttery to Applications" as NSString).draw(in: NSRect(x: 0, y: top(340), width: width, height: 20), withAttributes: hint)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
