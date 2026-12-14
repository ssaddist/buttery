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

color(0xF3E9D2).setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()

func top(_ y: CGFloat) -> CGFloat { height - y }

func text(_ s: String, size: CGFloat, weight: NSFont.Weight, color c: NSColor, centerY: CGFloat) {
    let font = NSFont.systemFont(ofSize: size, weight: weight)
    let str = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: c])
    let sz = str.size()
    str.draw(at: NSPoint(x: (width - sz.width) / 2, y: top(centerY) - sz.height / 2))
}

color(0x1B1610, 0.18).setStroke()
let frame = NSBezierPath(roundedRect: NSRect(x: 16, y: 16, width: width - 32, height: height - 32), xRadius: 4, yRadius: 4)
frame.lineWidth = 1
frame.stroke()

let title = NSFont.systemFont(ofSize: 26, weight: .bold)
let rounded = title.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 26) } ?? title
let name = NSAttributedString(string: "Buttery", attributes: [.font: rounded, .foregroundColor: color(0x1B1610)])
name.draw(at: NSPoint(x: (width - name.size().width) / 2, y: top(48) - name.size().height / 2))
text("Drag Buttery to Applications  ·  Перетащите Buttery в «Программы»", size: 13, weight: .regular,
     color: color(0x5C5140), centerY: 78)

let y = top(190)
let arrow = NSBezierPath()
arrow.lineWidth = 2
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
arrow.move(to: NSPoint(x: 296, y: y))
arrow.line(to: NSPoint(x: 364, y: y))
arrow.move(to: NSPoint(x: 354, y: y + 9))
arrow.line(to: NSPoint(x: 364, y: y))
arrow.line(to: NSPoint(x: 354, y: y - 9))
color(0x8A6D2F).setStroke()
arrow.stroke()

text("First launch: System Settings → Privacy & Security → Open Anyway", size: 11, weight: .regular,
     color: color(0x5C5140), centerY: 336)

for step in 0...10 {
    let x = 180 + CGFloat(step) * 30
    color(0x1B1610, 0.35).setFill()
    NSRect(x: x, y: top(300), width: 1, height: step % 5 == 0 ? 8 : 4).fill()
}
text("Первый запуск: «Конфиденциальность и безопасность» → «Всё равно открыть»", size: 11, weight: .regular,
     color: color(0x5C5140), centerY: 354)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
