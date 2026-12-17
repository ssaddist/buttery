import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

struct Palette {
    let background = Color(hex: 0x0B0B0C)
    let text = Color(hex: 0xF4F3EF)
    let text2 = Color(hex: 0xA1A1AA)
    let text3 = Color(hex: 0x85858E)
    let card = Color(hex: 0x141416)
    let cardStroke = Color(hex: 0x242428)
    let control = Color(hex: 0x1E1E22)
    let track = Color.white.opacity(0.18)
    let accent = Color(hex: 0xFF6B3D)
    let onAccent = Color(hex: 0x1A0A04)
    let danger = Color(hex: 0xFF7A7A)
    let windowRadius: CGFloat = 32
    let windowInset: CGFloat = 14
    var cardRadius: CGFloat { windowRadius - windowInset }

    static let butter = Palette()

    func number(_ size: CGFloat) -> Font { .system(size: size, weight: .medium, design: .monospaced) }
    func label(_ size: CGFloat = 10) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }

    func tint(for state: ChargeState) -> Color {
        switch state {
        case .heat, .unsupported: return danger
        case .system, .onBattery: return text2
        default: return accent
        }
    }
}

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette.butter }
private struct GlassKey: EnvironmentKey { static let defaultValue = 0.75 }
private struct SurfaceOpacityKey: EnvironmentKey { static let defaultValue = 1.0 }

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
    var liquidGlass: Double {
        get { self[GlassKey.self] }
        set { self[GlassKey.self] = newValue }
    }
    var surfaceOpacity: Double {
        get { self[SurfaceOpacityKey.self] }
        set { self[SurfaceOpacityKey.self] = newValue }
    }
}

struct Card<Content: View>: View {
    @Environment(\.palette) private var p
    @Environment(\.surfaceOpacity) private var opacity
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(RoundedRectangle(cornerRadius: p.cardRadius, style: .continuous), fill: p.card.opacity(opacity))
            .overlay(RoundedRectangle(cornerRadius: p.cardRadius, style: .continuous).strokeBorder(p.cardStroke))
    }
}

struct SectionLabel: View {
    let text: String
    @Environment(\.palette) private var p

    var body: some View {
        Text(text.uppercased()).font(p.label()).tracking(1.2).foregroundStyle(p.text3)
    }
}

struct Divider1: View {
    var inset: CGFloat = 16
    @Environment(\.palette) private var p

    var body: some View { Rectangle().fill(p.cardStroke).frame(height: 1).padding(.horizontal, inset) }
}

struct FooterButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void
    @Environment(\.palette) private var p
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(hover ? p.text : p.text2)
                .frame(maxWidth: .infinity).frame(height: p.cardRadius * 2)
                .glassCapsule(fallback: hover ? p.control : p.card)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .animation(.easeOut(duration: 0.15), value: hover)
    }
}

struct CapsuleItem: Identifiable {
    let id: String
    let title: String
    var icon: String? = nil
    let active: Bool
    var help: String = ""
    let action: () -> Void
}

struct CapsuleRow: View {
    let items: [CapsuleItem]
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items) { item in
                Button(action: item.action) {
                    HStack(spacing: 5) {
                        if let icon = item.icon { Image(systemName: icon).font(.system(size: 11)) }
                        Text(item.title).font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 7)
                    .foregroundStyle(item.active ? p.onAccent : p.text2)
                    .background(Capsule().fill(item.active ? p.accent : .clear))
                    .contentShape(Capsule())
                    .animation(.easeOut(duration: 0.18), value: item.active)
                }
                .buttonStyle(.plain)
                .help(item.help)
                .accessibilityAddTraits(item.active ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(p.control))
    }
}

struct LevelSlider: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
    let onChange: (Double) -> Void
    @Environment(\.palette) private var p

    private let knob: CGFloat = 16

    private func snap(_ v: Double) -> Double {
        min(max((v / step).rounded() * step, range.lowerBound), range.upperBound)
    }

    var body: some View {
        GeometryReader { geo in
            let travel = max(1, geo.size.width - knob)
            let span = range.upperBound - range.lowerBound
            let x = travel * CGFloat(min(max((value - range.lowerBound) / span, 0), 1))
            ZStack(alignment: .leading) {
                Capsule().fill(p.track).frame(height: 6)
                Capsule().fill(p.accent).frame(width: x + knob / 2, height: 6)
                Circle().fill(p.text).frame(width: knob, height: knob).offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                onChange(snap(range.lowerBound + Double((drag.location.x - knob / 2) / travel) * span))
            })
        }
        .frame(height: 20)
        .keyboardFocusable()
        .onMoveCommand { direction in
            onChange(snap(value + (direction == .left || direction == .down ? -step : step)))
        }
        .accessibilityRepresentation {
            Slider(value: Binding(get: { min(max(value, range.lowerBound), range.upperBound) }, set: onChange),
                   in: range, step: step) { Text(title) }
        }
    }
}

struct PillToggleStyle: ToggleStyle {
    @Environment(\.palette) private var p

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            Capsule()
                .fill(configuration.isOn ? p.accent : p.track)
                .frame(width: 38, height: 22)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(configuration.isOn ? p.onAccent : p.text).padding(3)
                }
                .animation(.easeOut(duration: 0.15), value: configuration.isOn)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

struct AccentButtonStyle: ButtonStyle {
    let filled: Bool
    @Environment(\.palette) private var p

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(filled ? p.onAccent : p.text)
            .padding(.horizontal, 16).padding(.vertical, 7)
            .glassCapsule(fallback: filled ? p.accent : p.control, tint: filled ? p.accent : nil)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension View {
    @ViewBuilder func keyboardFocusable() -> some View {
        if #available(macOS 14, *) { focusable(interactions: .activate) } else { focusable() }
    }

    func glassCapsule(fallback: Color, tint: Color? = nil) -> some View {
        glassSurface(Capsule(), fill: fallback, tint: tint)
    }

    func glassSurface<S: Shape>(_ shape: S, fill: Color, tint: Color? = nil) -> some View {
        modifier(GlassSurface(shape: shape, fill: fill, tint: tint))
    }
}

struct GlassSurface<S: Shape>: ViewModifier {
    let shape: S
    let fill: Color
    let tint: Color?
    @Environment(\.liquidGlass) private var amount

    func body(content: Content) -> some View {
        content.background {
            ZStack {
                if #available(macOS 26, *), amount > 0 {
                    Color.clear.glassEffect(.regular.tint(tint), in: shape)
                    shape.fill(fill.opacity(1 - amount))
                } else {
                    shape.fill(fill)
                }
            }
        }
    }
}

struct WindowRounder: NSViewRepresentable {
    let radius: CGFloat

    func makeNSView(context: Context) -> NSView { Probe(radius: radius) }
    func updateNSView(_ nsView: NSView, context: Context) {}

    final class Probe: NSView {
        private let radius: CGFloat

        init(radius: CGFloat) {
            self.radius = radius
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) { fatalError() }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window, let frameView = window.contentView?.superview else { return }
            window.isOpaque = false
            window.backgroundColor = .clear
            frameView.wantsLayer = true
            frameView.layer?.cornerRadius = radius
            frameView.layer?.cornerCurve = .continuous
            frameView.layer?.masksToBounds = true
            window.invalidateShadow()
        }
    }
}
