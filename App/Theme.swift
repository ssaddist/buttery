import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

enum Butter {
    static let bg = Color(hex: 0x1B1610)
    static let rule = Color(hex: 0xF3E9D2, opacity: 0.13)
    static let fill = Color(hex: 0xF3E9D2, opacity: 0.06)
    static let text = Color(hex: 0xF3E9D2)
    static let text2 = Color(hex: 0xF3E9D2, opacity: 0.70)
    static let text3 = Color(hex: 0xF3E9D2, opacity: 0.52)
    static let butter = Color(hex: 0xD9BC74)
    static let ink = Color(hex: 0x1B1610)
    static let alert = Color(hex: 0xCF7E62)
    static let radius: CGFloat = 4

    static func tint(for state: ChargeState) -> Color {
        switch state {
        case .heat, .unsupported: return alert
        case .system, .onBattery: return text3
        default: return butter
        }
    }
}

struct Rule: View {
    var vertical = false
    var body: some View {
        Rectangle().fill(Butter.rule).frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
    }
}

struct SegmentButtonStyle: ButtonStyle {
    var active = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 4)
            .foregroundStyle(active ? Butter.ink : Butter.text)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(active ? Butter.butter : configuration.isPressed ? Butter.fill : .clear)
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.18), value: active)
    }
}

struct Segments<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        HStack(spacing: 0) { content }
            .fixedSize(horizontal: false, vertical: true)
            .clipShape(RoundedRectangle(cornerRadius: Butter.radius))
            .overlay(RoundedRectangle(cornerRadius: Butter.radius).strokeBorder(Butter.rule))
    }
}
