import SwiftUI

/// Visual design tokens for the "Holo Glass" aesthetic: bright frosted crystal
/// on a light surface, with a soft icy-blue glow on reactive keys.
///
/// The look is built from four ideas:
/// 1. A bright, cool light backdrop so clear glass and soft glow read cleanly.
/// 2. Translucent white keycaps with a light-catching top edge (fake glass).
/// 3. An icy blue-white glow + deep-blue label on active keys.
/// 4. Restraint: almost no color until a key reacts.
enum HoloTheme {
    // MARK: Accent — icy blue
    /// Reactive glow color (halo + active border).
    static let glow = Color(red: 0.46, green: 0.72, blue: 1.0)
    /// Brighter core of the glow.
    static let glowCore = Color(red: 0.78, green: 0.90, blue: 1.0)
    /// Deep blue used for active key labels and primary accents.
    static let accent = Color(red: 0.13, green: 0.34, blue: 0.66)

    // Back-compat aliases used elsewhere in the app.
    static let cyan = glow
    static let blue = accent
    static let live = glow
    /// Warning / error signal (clear red rather than holographic pink).
    static let pink = Color(red: 0.90, green: 0.28, blue: 0.30)
    static let magenta = accent

    /// Cool blue gradient for section titles on the light surface.
    static let holographic = LinearGradient(
        colors: [accent, Color(red: 0.20, green: 0.50, blue: 0.85)],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let holographicSoft = LinearGradient(
        colors: [glow.opacity(0.6), glowCore.opacity(0.6)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: Glass key surfaces
    static let keyText = Color(white: 0.24)
    static let keySubText = Color(white: 0.46)
    static let keyFillTop = Color.white.opacity(0.62)
    static let keyFillBottom = Color.white.opacity(0.30)

    /// White highlight that catches light along the top of glass surfaces.
    static let glassEdge = LinearGradient(
        colors: [Color.white.opacity(0.95), Color.white.opacity(0.15)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Hairline that grounds the bottom edge of a glass surface.
    static let glassBottomEdge = Color(white: 0.55).opacity(0.35)

    // MARK: Backdrop
    static let backdropTop = Color(red: 0.95, green: 0.96, blue: 0.98)
    static let backdropBottom = Color(red: 0.86, green: 0.89, blue: 0.93)

    static let cornerRadius: CGFloat = 22
    static let keyCornerRadius: CGFloat = 11
}

// MARK: - Background

/// Bright, softly-lit backdrop: cool light gradient + faint light blooms and a
/// subtle reflective floor, evoking the studio surface in the references.
struct HolographicBackground: View {
    @State private var drift = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [HoloTheme.backdropTop, HoloTheme.backdropBottom],
                startPoint: .top,
                endPoint: .bottom
            )

            // Soft drifting light blooms — barely-there, like window light.
            RadialGradient(
                colors: [Color.white.opacity(0.85), .clear],
                center: drift ? .topLeading : .top,
                startRadius: 5,
                endRadius: 640
            )
            .blendMode(.screen)

            RadialGradient(
                colors: [HoloTheme.glow.opacity(0.18), .clear],
                center: drift ? .bottomTrailing : .trailing,
                startRadius: 5,
                endRadius: 560
            )
            .blendMode(.plusLighter)
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 16).repeatForever(autoreverses: true)) {
                drift.toggle()
            }
        }
    }
}

// MARK: - Glass panel

/// A frosted-glass container with a bright light-catching edge, a grounding
/// bottom hairline, and a soft depth shadow.
struct GlassPanel<Content: View>: View {
    var glow: Bool = false
    @ViewBuilder var content: Content

    var body: some View {
        content
            .background(.ultraThinMaterial, in: shape)
            .overlay(
                shape.fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.45), Color.white.opacity(0.12)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            )
            .overlay(shape.stroke(HoloTheme.glassEdge, lineWidth: 1.2))
            .overlay(
                shape.stroke(HoloTheme.glow.opacity(glow ? 0.5 : 0.0), lineWidth: 1.2)
            )
            .clipShape(shape)
            .shadow(color: Color(white: 0.4).opacity(0.25), radius: 24, x: 0, y: 16)
            .shadow(color: HoloTheme.glow.opacity(glow ? 0.30 : 0.0), radius: 26)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: HoloTheme.cornerRadius, style: .continuous)
    }
}

extension View {
    /// Wrap content in a `GlassPanel` with standard inner padding.
    func glassPanel(padding: CGFloat = 18, glow: Bool = false) -> some View {
        GlassPanel(glow: glow) {
            self.padding(padding)
        }
    }

    /// Section heading styled with the cool blue accent gradient.
    func holoSectionTitle() -> some View {
        self
            .font(.system(.headline, design: .rounded).weight(.semibold))
            .foregroundStyle(HoloTheme.holographic)
    }

    /// Floating glass effect: layered shadows + a gentle perspective tilt so
    /// the slab appears lifted off the surface.
    func floatingEffect(scale: CGFloat = 1.0) -> some View {
        self
            .rotation3DEffect(.degrees(-1.5), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            // Deep ambient shadow
            .shadow(color: Color(white: 0.3).opacity(0.18 * scale), radius: 40 * scale, x: 0, y: 20 * scale)
            // Tight contact shadow
            .shadow(color: Color(white: 0.25).opacity(0.22), radius: 6, x: 0, y: 4)
            // Cool glow halo
            .shadow(color: HoloTheme.glow.opacity(0.10), radius: 28 * scale, x: 0, y: 8 * scale)
    }
}
