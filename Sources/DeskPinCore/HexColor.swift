import AppKit
import SwiftUI

public enum HexColor {
    public static func parse(_ hex: String) -> (red: Double, green: Double, blue: Double)? {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }
        guard cleaned.count == 6,
              let value = UInt64(cleaned, radix: 16) else {
            return nil
        }

        let red = Double((value >> 16) & 0xFF) / 255.0
        let green = Double((value >> 8) & 0xFF) / 255.0
        let blue = Double(value & 0xFF) / 255.0
        return (red, green, blue)
    }

    public static func normalizedHex(
        _ hex: String,
        fallback: String = BadgePresets.defaultColorHex
    ) -> String {
        guard let parsed = parse(hex) else {
            return fallback
        }
        return format(red: parsed.red, green: parsed.green, blue: parsed.blue)
    }

    public static func format(red: Double, green: Double, blue: Double) -> String {
        let r = Int((min(max(red, 0.0), 1.0) * 255.0).rounded())
        let g = Int((min(max(green, 0.0), 1.0) * 255.0).rounded())
        let b = Int((min(max(blue, 0.0), 1.0) * 255.0).rounded())
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    public static func preferredForegroundIsDark(forHex hex: String) -> Bool {
        let rgb = parse(hex) ?? parse(BadgePresets.defaultColorHex) ?? (0.231, 0.510, 0.965)
        let luminance = 0.2126 * rgb.red + 0.7152 * rgb.green + 0.0722 * rgb.blue
        return luminance > 0.55
    }

    public static func nsColor(hex: String, alpha: CGFloat = 1.0) -> NSColor {
        let rgb = parse(hex) ?? parse(BadgePresets.defaultColorHex) ?? (0.231, 0.510, 0.965)
        return NSColor(
            srgbRed: CGFloat(rgb.red),
            green: CGFloat(rgb.green),
            blue: CGFloat(rgb.blue),
            alpha: alpha
        )
    }

    public static func color(hex: String, opacity: Double = 1.0) -> Color {
        let rgb = parse(hex) ?? parse(BadgePresets.defaultColorHex) ?? (0.231, 0.510, 0.965)
        return Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: opacity)
    }
}
