import AppKit
import DeskPinCore
import SwiftUI

struct BadgeEditorView: View {
    let title: String
    let confirmLabel: String
    let initialBadge: BadgeItem?
    let onCancel: () -> Void
    let onSave: (_ name: String, _ symbolName: String, _ colorHex: String, _ isClickThrough: Bool) -> Void

    @State private var name: String
    @State private var symbolName: String
    @State private var colorHex: String
    @State private var customColor: Color
    @State private var isClickThrough: Bool
    @FocusState private var isNameFocused: Bool

    init(
        initialBadge: BadgeItem?,
        onCancel: @escaping () -> Void,
        onSave: @escaping (_ name: String, _ symbolName: String, _ colorHex: String, _ isClickThrough: Bool) -> Void
    ) {
        self.title = initialBadge == nil ? "New Badge" : "Edit Badge"
        self.confirmLabel = initialBadge == nil ? "Create" : "Save"
        self.initialBadge = initialBadge
        self.onCancel = onCancel
        self.onSave = onSave

        let initialHex = initialBadge?.colorHex ?? BadgePresets.defaultColorHex
        _name = State(initialValue: initialBadge?.name ?? "")
        _symbolName = State(initialValue: initialBadge?.symbolName ?? BadgePresets.defaultSymbolName)
        _colorHex = State(initialValue: initialHex)
        _customColor = State(initialValue: HexColor.color(hex: initialHex))
        _isClickThrough = State(initialValue: initialBadge?.isClickThrough ?? false)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private let symbolColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 5)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            HStack {
                Spacer()
                BadgePillView(
                    name: trimmedName.isEmpty ? "Desktop" : trimmedName,
                    symbolName: symbolName,
                    colorHex: colorHex,
                    isClickThrough: isClickThrough,
                    includeHaloPadding: false
                )
                .shadow(color: .black.opacity(0.18), radius: 5, y: 2)
                Spacer()
            }
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )

            VStack(alignment: .leading, spacing: 6) {
                Text("Name")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                TextField("e.g. Work, Coding, Design", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .focused($isNameFocused)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Icon")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: symbolColumns, spacing: 6) {
                    ForEach(BadgePresets.symbols, id: \.self) { symbol in
                        let isSelected = symbolName == symbol
                        Button {
                            symbolName = symbol
                        } label: {
                            Image(systemName: symbol)
                                .font(.system(size: 13, weight: .medium))
                                .frame(maxWidth: .infinity, minHeight: 28)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(isSelected ? HexColor.color(hex: colorHex).opacity(0.24) : Color.primary.opacity(0.05))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(isSelected ? HexColor.color(hex: colorHex) : Color.clear, lineWidth: 1.5)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Color")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    ColorPicker("", selection: $customColor, supportsOpacity: false)
                        .labelsHidden()
                        .onChange(of: customColor) { _, newValue in
                            if let srgb = NSColor(newValue).usingColorSpace(.sRGB) {
                                colorHex = HexColor.format(
                                    red: Double(srgb.redComponent),
                                    green: Double(srgb.greenComponent),
                                    blue: Double(srgb.blueComponent)
                                )
                            }
                        }
                }

                HStack(spacing: 8) {
                    ForEach(BadgePresets.colors, id: \.hex) { swatch in
                        let isSelected = colorHex.caseInsensitiveCompare(swatch.hex) == .orderedSame
                        Button {
                            colorHex = swatch.hex
                            customColor = HexColor.color(hex: swatch.hex)
                        } label: {
                            Circle()
                                .fill(HexColor.color(hex: swatch.hex))
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color.white.opacity(isSelected ? 0.95 : 0.25), lineWidth: isSelected ? 2.5 : 1)
                                )
                                .shadow(color: isSelected ? HexColor.color(hex: swatch.hex).opacity(0.5) : .clear, radius: 3)
                        }
                        .buttonStyle(.plain)
                        .help(swatch.name)
                    }
                }
            }

            Toggle("Lock badge (click-through)", isOn: $isClickThrough)
                .font(.subheadline)
                .toggleStyle(.switch)
                .controlSize(.small)

            HStack {
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button(confirmLabel) {
                    onSave(trimmedName, symbolName, colorHex, isClickThrough)
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(trimmedName.isEmpty)
            }
        }
        .padding(14)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                isNameFocused = true
            }
        }
    }
}
