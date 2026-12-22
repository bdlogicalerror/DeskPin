import DeskPinCore
import SwiftUI

@MainActor
final class BadgePulseState: ObservableObject {
    @Published private(set) var pulseID: Int = 0

    func trigger() {
        pulseID &+= 1
    }
}

struct BadgePillView: View {
    static let haloPadding: CGFloat = 12

    let name: String
    let symbolName: String
    let colorHex: String
    let isClickThrough: Bool
    var includeHaloPadding: Bool = true
    @ObservedObject var pulseState: BadgePulseState

    @State private var ringExpansion: CGFloat = 0
    @State private var ringOpacity: Double = 0
    @State private var pillScale: CGFloat = 1.0
    @State private var isHovered: Bool = false

    init(
        name: String,
        symbolName: String,
        colorHex: String,
        isClickThrough: Bool,
        includeHaloPadding: Bool = true,
        pulseState: BadgePulseState = BadgePulseState()
    ) {
        self.name = name
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.isClickThrough = isClickThrough
        self.includeHaloPadding = includeHaloPadding
        self.pulseState = pulseState
    }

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
            ? Color.black.opacity(0.18)
            : Color.white.opacity(0.32)
    }

    private var ringColor: Color {
        HexColor.preferredForegroundIsDark(forHex: colorHex)
            ? Color.black.opacity(0.7)
            : tintColor
    }

    var body: some View {
        pillContent
            .scaleEffect(pillScale)
            .overlay {
                // Focus ring on hover (unlocked badges only)
                if isHovered && !isClickThrough {
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.85), lineWidth: 2)
                        .padding(-3)
                        .shadow(color: tintColor.opacity(0.7), radius: 5)
                }

                // Expanding animated pulse ring
                Capsule(style: .continuous)
                    .stroke(ringColor, lineWidth: 3)
                    .padding(-ringExpansion)
                    .opacity(ringOpacity)
            }
            .padding(includeHaloPadding ? Self.haloPadding : 0)
            .fixedSize(horizontal: true, vertical: true)
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.16)) {
                    isHovered = hovering
                }
            }
            .onChange(of: pulseState.pulseID) { _, _ in
                playPulseAnimation()
            }
    }

    private var pillContent: some View {
        HStack(spacing: 9) {
            Image(systemName: symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(foregroundColor)

            Text(name)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(foregroundColor)
                .lineLimit(1)
                .truncationMode(.tail)

            if isClickThrough {
                Image(systemName: "lock.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(foregroundColor.opacity(0.78))
            }
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 10)
        .frame(maxWidth: 320)
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(tintColor.opacity(0.88))
                )
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(borderColor, lineWidth: 1.25)
        )
    }

    private func playPulseAnimation() {
        ringExpansion = 0
        ringOpacity = 0.95
        pillScale = 1.0

        withAnimation(.easeOut(duration: 0.16)) {
            pillScale = 1.06
        }
        withAnimation(.easeOut(duration: 0.72)) {
            ringExpansion = Self.haloPadding - 2
            ringOpacity = 0.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.62)) {
                pillScale = 1.0
            }
        }
    }
}
