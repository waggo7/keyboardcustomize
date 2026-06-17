import KeyboardGUICore
import SwiftUI

// MARK: - HUD container

/// Live holographic keyboard. Keys light up with a soft icy-blue glow as they
/// are pressed. Scales via S/M/L presets or a free slider. The Full layout adds
/// a nav cluster and numpad beside the main block.
struct KeyboardHUDView: View {
    var layout: HUDLayout
    var pressed: Set<UInt16>
    var modifiers: KeyboardModifierSet
    var isMonitoring: Bool
    @Binding var selectedKind: HUDLayout.Kind
    @Binding var hudSize: HUDSize
    @Binding var hudScale: CGFloat

    private let unitGap: CGFloat = 7

    var body: some View {
        VStack(spacing: 16) {
            windowHeader
            LayoutToggle(selection: $selectedKind)
            SizeBar(size: $hudSize, scale: $hudScale)
            keyboardBody
                .floatingEffect(scale: effectiveScale)
                .scaleEffect(effectiveScale, anchor: .top)
                .frame(height: totalHudHeight * effectiveScale)
        }
        .padding(22)
        .glassPanel(padding: 0, glow: isMonitoring)
    }

    private var effectiveScale: CGFloat {
        hudSize == .custom ? hudScale : hudSize.scale
    }

    // MARK: Keyboard body (main + optional nav + numpad)

    @ViewBuilder
    private var keyboardBody: some View {
        GeometryReader { geo in
            let keyUnit = keyUnitWidth(for: mainWidth(total: geo.size.width))
            if layout.kind == .fullSize,
               let navRows = layout.navRows,
               let numpadRows = layout.numpadRows {
                HStack(alignment: .top, spacing: unitGap * 2.5) {
                    mainBlock(keyUnit: keyUnit)
                    navCluster(rows: navRows, keyUnit: keyUnit)
                    numpad(rows: numpadRows, keyUnit: keyUnit)
                }
            } else {
                mainBlock(keyUnit: keyUnit)
            }
        }
        .frame(height: totalHudHeight)
    }

    private func mainBlock(keyUnit: CGFloat) -> some View {
        VStack(spacing: unitGap) {
            ForEach(Array(layout.rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: unitGap) {
                    ForEach(row) { key in
                        KeycapView(key: key, unit: keyUnit,
                                   active: key.isActive(pressed: pressed, modifiers: modifiers))
                    }
                }
            }
        }
    }

    private func navCluster(rows: [[HUDKey]], keyUnit: CGFloat) -> some View {
        VStack(spacing: unitGap) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: unitGap) {
                    ForEach(row) { key in
                        KeycapView(key: key, unit: keyUnit,
                                   active: key.isActive(pressed: pressed, modifiers: modifiers))
                    }
                }
            }
        }
    }

    private func numpad(rows: [[HUDKey]], keyUnit: CGFloat) -> some View {
        // Numpad has tall keys (+, Enter) that span 2 rows. Render with ZStack
        // alignment so tall keys overlay the row below them visually.
        VStack(spacing: unitGap) {
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                HStack(alignment: .top, spacing: unitGap) {
                    ForEach(row) { key in
                        // Skip keys already rendered as tall in the previous row.
                        if key.height <= 1.0 || idx == 0 || idx == 1 || idx == 3 {
                            KeycapView(key: key, unit: keyUnit,
                                       active: key.isActive(pressed: pressed, modifiers: modifiers),
                                       heightOverride: key.height > 1.0
                                           ? keyUnit * CGFloat(key.height) + unitGap
                                           : nil)
                        }
                    }
                }
            }
        }
    }

    // MARK: Window-style header

    private var windowHeader: some View {
        ZStack {
            HStack(spacing: 7) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle()
                        .fill(Color(white: 0.6).opacity(0.45))
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 0.5))
                }
                Spacer()
            }
            HStack(spacing: 8) {
                Text("Keyboard HUD")
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundStyle(HoloTheme.keyText)
                statusPill
            }
        }
    }

    private var statusPill: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(isMonitoring ? HoloTheme.glow : Color(white: 0.6))
                .frame(width: 6, height: 6)
                .shadow(color: isMonitoring ? HoloTheme.glow : .clear, radius: 4)
            Text(isMonitoring ? "live" : "paused")
                .font(.caption2.weight(.medium))
                .foregroundStyle(HoloTheme.keySubText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.6), lineWidth: 0.75))
    }

    // MARK: Sizing helpers

    private var totalHudHeight: CGFloat {
        let rows = CGFloat(layout.rows.count)
        return rows * 50 + (rows - 1) * unitGap
    }

    /// When Full layout, reserve space for nav+numpad columns: each is 3 keys wide.
    private func mainWidth(total: CGFloat) -> CGFloat {
        guard layout.kind == .fullSize else { return total }
        let navWidth  = CGFloat(3) * (total / 20)  // rough allocation
        let padWidth  = CGFloat(4) * (total / 20)
        return max(total * 0.6, total - navWidth - padWidth - unitGap * 4)
    }

    private func keyUnitWidth(for available: CGFloat) -> CGFloat {
        let units = CGFloat(layout.unitWidth)
        let totalGap = unitGap * CGFloat(maxKeysInRow - 1)
        return max(20, (available - totalGap) / units)
    }

    private var maxKeysInRow: Int {
        layout.rows.map(\.count).max() ?? 1
    }
}

// MARK: - Layout toggle (3 segments)

private struct LayoutToggle: View {
    @Binding var selection: HUDLayout.Kind

    var body: some View {
        HStack(spacing: 0) {
            ForEach(HUDLayout.Kind.allCases) { kind in
                let isOn = selection == kind
                Text(kind.rawValue)
                    .font(.system(size: 13, design: .rounded).weight(isOn ? .semibold : .medium))
                    .foregroundStyle(isOn ? HoloTheme.accent : HoloTheme.keySubText)
                    .frame(width: 86, height: 30)
                    .background {
                        if isOn {
                            Capsule()
                                .fill(.thinMaterial)
                                .overlay(Capsule().fill(Color.white.opacity(0.55)))
                                .overlay(Capsule().stroke(Color.white.opacity(0.9), lineWidth: 1))
                                .shadow(color: HoloTheme.glow.opacity(0.2), radius: 5)
                                .padding(2)
                        }
                    }
                    .contentShape(Capsule())
                    .onTapGesture {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            selection = kind
                        }
                    }
            }
        }
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.55), lineWidth: 1))
    }
}

// MARK: - Size bar (S / M / L + custom slider)

private struct SizeBar: View {
    @Binding var size: HUDSize
    @Binding var scale: CGFloat

    var body: some View {
        HStack(spacing: 10) {
            ForEach([HUDSize.small, .medium, .large], id: \.id) { preset in
                let isOn = size == preset
                Text(preset.rawValue)
                    .font(.system(size: 12, weight: isOn ? .semibold : .regular, design: .rounded))
                    .foregroundStyle(isOn ? HoloTheme.accent : HoloTheme.keySubText)
                    .frame(width: 34, height: 26)
                    .background {
                        if isOn {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Color.white.opacity(0.65))
                                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .stroke(Color.white.opacity(0.9), lineWidth: 1))
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { size = preset }
                    }
            }

            // Custom toggle
            let isCustom = size == .custom
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 13))
                .foregroundStyle(isCustom ? HoloTheme.accent : HoloTheme.keySubText)
                .frame(width: 34, height: 26)
                .background {
                    if isCustom {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.white.opacity(0.65))
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(Color.white.opacity(0.9), lineWidth: 1))
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { size = .custom }
                }

            if isCustom {
                Slider(value: $scale, in: 0.5...2.0, step: 0.05)
                    .tint(HoloTheme.accent)
                    .frame(width: 140)
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .leading)))

                Text(String(format: "%.0f%%", scale * 100))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(HoloTheme.keySubText)
                    .frame(width: 38)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .stroke(Color.white.opacity(0.5), lineWidth: 0.8))
    }
}

// MARK: - Glass keycap

private struct KeycapView: View {
    var key: HUDKey
    var unit: CGFloat
    var active: Bool
    var heightOverride: CGFloat? = nil

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: HoloTheme.keyCornerRadius, style: .continuous)
        let h = heightOverride ?? 46

        keyLabel
            .frame(width: width, height: h)
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.fill(fillGradient))
            .overlay(shape.stroke(HoloTheme.glassEdge, lineWidth: 1))
            .overlay(shape.stroke(active ? HoloTheme.glow : Color.clear, lineWidth: active ? 1.6 : 0))
            .clipShape(shape)
            .shadow(color: Color(white: 0.5).opacity(0.26), radius: 3, x: 0, y: 2)
            .shadow(color: active ? HoloTheme.glow.opacity(0.9) : .clear, radius: active ? 14 : 0)
            .scaleEffect(active ? 1.05 : 1.0)
            .animation(.spring(response: 0.16, dampingFraction: 0.55), value: active)
            .opacity(key.isSpacer ? 0 : 1)
    }

    @ViewBuilder
    private var keyLabel: some View {
        if let secondary = key.secondary, !key.isSpacer {
            VStack(spacing: 1) {
                Text(secondary)
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(active ? HoloTheme.accent.opacity(0.85) : HoloTheme.keySubText)
                Text(key.label)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(textColor)
            }
        } else {
            Text(key.label)
                .font(.system(size: labelSize, weight: .medium, design: .rounded))
                .foregroundStyle(textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .padding(.horizontal, 3)
        }
    }

    private var textColor: Color {
        active ? HoloTheme.accent : HoloTheme.keyText
    }

    private var fillGradient: LinearGradient {
        if active {
            return LinearGradient(
                colors: [HoloTheme.glowCore.opacity(0.85), HoloTheme.glow.opacity(0.45)],
                startPoint: .top, endPoint: .bottom
            )
        }
        return LinearGradient(
            colors: [HoloTheme.keyFillTop, HoloTheme.keyFillBottom],
            startPoint: .top, endPoint: .bottom
        )
    }

    private var width: CGFloat { unit * CGFloat(key.width) }

    private var labelSize: CGFloat { key.label.count > 2 ? 10 : 14 }
}
