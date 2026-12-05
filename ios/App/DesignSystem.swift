import SwiftUI
import UIKit

// MARK: - Brand palette (matches the 2.0 app icon)
enum Brand {
    static let ink = Color(red: 0.043, green: 0.165, blue: 0.333)      // #0B2A55
    static let ocean = Color(red: 0.039, green: 0.298, blue: 0.549)    // #0A4C8C
    static let sky = Color(red: 0.055, green: 0.498, blue: 0.722)      // #0E7FB8
    static let mint = Color(red: 0.059, green: 0.702, blue: 0.549)     // #0FB38C
    static let amber = Color(red: 0.937, green: 0.596, blue: 0.122)
    static let coral = Color(red: 0.882, green: 0.278, blue: 0.267)
    static let gradient = LinearGradient(colors: [ink, ocean, sky], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let field = Color(uiColor: .tertiarySystemGroupedBackground)
    static let canvas = Color(uiColor: .systemGroupedBackground)
}

// Kind → semantic colour, shared by results, tools and reports.
func kindColor(_ kind: String) -> Color {
    switch kind {
    case "danger": return Brand.coral
    case "ok": return Brand.mint
    case "warn": return Brand.amber
    default: return .secondary
    }
}
func kindSymbol(_ kind: String) -> String {
    switch kind {
    case "danger": return "exclamationmark.octagon.fill"
    case "ok": return "checkmark.seal.fill"
    case "warn": return "exclamationmark.triangle.fill"
    default: return "minus.circle.fill"
    }
}

// MARK: - Components
struct Hero: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    var symbol = "heart.text.square"
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(eyebrow.uppercased()).font(.caption.weight(.semibold)).tracking(1.6).opacity(0.85)
                Spacer()
                Image(systemName: symbol).font(.system(size: 28, weight: .light)).accessibilityHidden(true)
            }
            Text(title).font(.system(.title, design: .rounded).weight(.bold)).fixedSize(horizontal: false, vertical: true)
            Text(subtitle).font(.subheadline).opacity(0.88).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .foregroundStyle(.white)
        .background {
            ZStack(alignment: .bottomTrailing) {
                Brand.gradient
                SectorMark().stroke(Color.white.opacity(0.12), lineWidth: 2).frame(width: 170, height: 150).offset(x: 40, y: 40)
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .shadow(color: Brand.ink.opacity(0.18), radius: 14, y: 8)
    }
}

// Ultrasound sector outline used as a quiet brand motif.
struct SectorMark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let apex = CGPoint(x: rect.midX, y: rect.minY)
        let r: CGFloat = rect.height
        let c: CGFloat = 0.5 // cos 60°
        let sn: CGFloat = 0.8660254 // sin 60°
        p.move(to: apex)
        p.addArc(center: apex, radius: r, startAngle: .degrees(60), endAngle: .degrees(120), clockwise: false)
        p.closeSubpath()
        let fractions: [CGFloat] = [0.45, 0.7]
        for f in fractions {
            p.move(to: CGPoint(x: apex.x + r * f * c, y: apex.y + r * f * sn))
            p.addArc(center: apex, radius: r * f, startAngle: .degrees(60), endAngle: .degrees(120), clockwise: false)
        }
        return p
    }
}

struct Panel<Content: View>: View {
    let title: String
    let icon: String
    var tint: Color = Brand.ocean
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(tint)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(17)
        .background(Brand.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct StatusBanner: View {
    let kind: String
    let title: String
    let detail: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: kindSymbol(kind)).font(.title2).foregroundStyle(kindColor(kind))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(15)
        .background(kindColor(kind).opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(kindColor(kind).opacity(0.35), lineWidth: 1))
    }
}

struct Chip: View {
    let text: String
    var color: Color = Brand.ocean
    var body: some View {
        Text(text).font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 5)
            .background(color.opacity(0.14), in: Capsule()).foregroundStyle(color)
    }
}

struct ActionTile: View {
    let title: String
    let subtitle: String
    let icon: String
    var tint: Color = Brand.ocean
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(LinearGradient(colors: [tint, Brand.ink], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary).lineLimit(2)
            Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 128, alignment: .topLeading)
        .padding(14)
        .background(Brand.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct StatCard: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value).font(.system(.title2, design: .rounded).weight(.bold)).foregroundStyle(Brand.ocean)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(Brand.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

enum Haptics {
    static func success() {
        guard UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        guard UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
    static func tap() {
        guard UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
