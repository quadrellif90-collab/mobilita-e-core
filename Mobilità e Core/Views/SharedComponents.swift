//
//  SharedComponents.swift
//  Mobilità e Core
//

import SwiftUI

enum Palette {
    static let accent = Color(red: 0.06, green: 0.42, blue: 0.42)
    static let teal = accent
    static let indigo = Color(red: 0.30, green: 0.32, blue: 0.65)
    static let orange = Color(red: 0.90, green: 0.45, blue: 0.15)
    static let rose = Color(red: 0.75, green: 0.30, blue: 0.45)
    static let green = Color(red: 0.18, green: 0.50, blue: 0.35)
    static let blue = Color(red: 0.15, green: 0.42, blue: 0.70)
    static let red = Color(red: 0.80, green: 0.28, blue: 0.25)
    static let purple = Color(red: 0.55, green: 0.35, blue: 0.65)
    static let amber = Color(red: 0.85, green: 0.60, blue: 0.15)

    static let background = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let inset = Color(uiColor: .tertiarySystemGroupedBackground)
}

struct TagChip: View {
    let text: String
    var tint: Color = .secondary

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tint.opacity(0.12), in: Capsule())
    }
}

struct FilterChip: View {
    let text: String
    let isSelected: Bool
    var tint: Color = Palette.accent
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? tint : Palette.inset, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var tint: Color = Palette.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(tint)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct IconBadge: View {
    let symbol: String
    var tint: Color = Palette.accent
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

struct PhaseHeader: View {
    let phase: Phase
    let count: Int

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(phase.color)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(phase.title)
                    .font(.headline)
                Text(phase.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(count) esercizi")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String
    let symbol: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(Palette.accent)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}


/// Dispone le viste in righe, andando a capo quando lo spazio finisce.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rowWidths: [CGFloat] = [0]
        var rowHeights: [CGFloat] = [0]

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            let currentWidth = rowWidths[rowWidths.count - 1]
            let neededWidth = currentWidth == 0 ? size.width : currentWidth + spacing + size.width

            if neededWidth > maxWidth, currentWidth > 0 {
                rowWidths.append(size.width)
                rowHeights.append(size.height)
            } else {
                rowWidths[rowWidths.count - 1] = neededWidth
                rowHeights[rowHeights.count - 1] = max(rowHeights[rowHeights.count - 1], size.height)
            }
        }

        let height = rowHeights.reduce(0, +) + spacing * CGFloat(max(0, rowHeights.count - 1))
        let width = rowWidths.max() ?? 0
        return CGSize(width: min(width, maxWidth), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}


/// Scala del fastidio 0–10, dagli stessi colori del diario del dolore.
enum PainScale {
    static func tint(for level: Int) -> Color {
        switch level {
        case 1...3: return Palette.green
        case 4...6: return Palette.orange
        case 7...10: return Palette.red
        default: return Color.secondary
        }
    }

    /// "3,2" con la virgola italiana.
    static func text(_ value: Double) -> String {
        String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }
}



/// Nessun risultato per una ricerca, con il comando per azzerarla.
struct SearchEmptyState: View {
    let query: String
    let message: String
    let onClear: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Palette.accent.opacity(0.7))

            Text("Nessun risultato per «\(query)»")
                .font(.headline)
                .multilineTextAlignment(.center)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onClear) {
                Label("Togli la ricerca", systemImage: "xmark")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
