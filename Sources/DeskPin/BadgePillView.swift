import DeskPinCore
import SwiftUI

struct BadgePillView: View {
    let name: String
    let symbolName: String
    let colorHex: String
    let isClickThrough: Bool

    private var tintColor: Color {
        HexColor.color(hex: colorHex)
    }

    private var foregroundColor: Color {
        HexColor.preferredForegroundIsDark(forHex: colorHex)
            ? Color.black.opacity(0.88)
            : Color.white
    }

    private var borderColor: Color {
        HexColor.preferredForegroundIsDark(forHex: colorHex)
            ? Color.black.opacity(0.16)
            : Color.white.opacity(0.28)
    }

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: symbolName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(foregroundColor)

            Text(name)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(foregroundColor)
                .lineLimit(1)
                .truncationMode(.tail)

            if isClickThrough {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(foregroundColor.opacity(0.75))
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 7)
        .frame(maxWidth: 260)
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(tintColor.opacity(0.84))
                )
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(borderColor, lineWidth: 1)
        )
        .fixedSize(horizontal: true, vertical: true)
    }
}
