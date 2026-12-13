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

color(0xF5F5F7).setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()

func top(_ y: CGFloat) -> CGFloat { height - y }

func text(_ s: String, size: CGFloat, weight: NSFont.Weight, color c: NSColor, centerY: CGFloat) {
    let font = NSFont.systemFont(ofSize: size, weight: weight)
    let str = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: c])
    let sz = str.size()
    str.draw(at: NSPoint(x: (width - sz.width) / 2, y: top(centerY) - sz.height / 2))
}

text("Buttery", size: 24, weight: .semibold, color: color(0x1D1D1F), centerY: 48)
text("Drag Buttery to Applications  ·  Перетащите Buttery в «Программы»", size: 13, weight: .regular,
     color: color(0x6E6E73), centerY: 78)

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
color(0xA1A1A6).setStroke()
arrow.stroke()

text("First launch: System Settings → Privacy & Security → Open Anyway", size: 11, weight: .regular,
     color: color(0x6E6E73), centerY: 336)
text("Первый запуск: «Конфиденциальность и безопасность» → «Всё равно открыть»", size: 11, weight: .regular,
     color: color(0x6E6E73), centerY: 354)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
