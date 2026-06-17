import Foundation

/// A single rendered key in the HUD.
///
/// A key glows when "active". Normal keys are active when their `keyCode` is in
/// `pressedKeyCodes`; modifier keys when their `modifier` is in `activeModifiers`.
public struct HUDKey: Identifiable, Equatable, Sendable {
    public let id: String
    public var label: String
    /// Optional shifted glyph shown above the base label (e.g. "!" over "1").
    public var secondary: String?
    public var keyCode: UInt16?
    public var modifier: KeyboardModifierSet?
    /// Width in key units, where 1.0 is a standard alphanumeric key.
    public var width: Double
    /// Height in key units. Most keys are 1.0; tall numpad keys (+ and Enter) are 2.0.
    public var height: Double
    /// Invisible spacer used to pad rows to align columns — no glow, no border.
    public var isSpacer: Bool

    public init(
        _ label: String,
        secondary: String? = nil,
        keyCode: UInt16? = nil,
        modifier: KeyboardModifierSet? = nil,
        width: Double = 1.0,
        height: Double = 1.0,
        isSpacer: Bool = false
    ) {
        self.id = "\(label)#\(keyCode.map(String.init) ?? "m\(modifier?.rawValue ?? 0)")#w\(width)#h\(height)#\(secondary ?? "")"
        self.label = label
        self.secondary = secondary
        self.keyCode = keyCode
        self.modifier = modifier
        self.width = width
        self.height = height
        self.isSpacer = isSpacer
    }

    public func isActive(pressed: Set<UInt16>, modifiers: KeyboardModifierSet) -> Bool {
        if isSpacer { return false }
        if let keyCode, pressed.contains(keyCode) { return true }
        if let modifier, modifiers.contains(modifier) { return true }
        return false
    }
}

// MARK: - Layout

/// A data-driven keyboard picture: ordered rows of keys for the main block,
/// plus optional nav-cluster and numpad column blocks (used in `.fullSize`).
public struct HUDLayout: Identifiable, Equatable, Sendable {
    public enum Kind: String, CaseIterable, Identifiable, Sendable {
        case compact    = "Compact"
        case tenkeyless = "TKL"
        case fullSize   = "Full"

        public var id: String { rawValue }
    }

    public var kind: Kind
    /// Main keyboard block rows.
    public var rows: [[HUDKey]]
    /// Optional nav-cluster rows (6-key block between main and numpad).
    public var navRows: [[HUDKey]]?
    /// Optional numpad rows.
    public var numpadRows: [[HUDKey]]?

    public var id: String { kind.rawValue }
    public var name: String { kind.rawValue }

    public init(kind: Kind, rows: [[HUDKey]], navRows: [[HUDKey]]? = nil, numpadRows: [[HUDKey]]? = nil) {
        self.kind = kind
        self.rows = rows
        self.navRows = navRows
        self.numpadRows = numpadRows
    }

    /// Total unit width of the widest main row — used to compute key sizing.
    public var unitWidth: Double {
        rows.map { $0.reduce(0) { $0 + $1.width } }.max() ?? 1
    }

    public static func make(_ kind: Kind) -> HUDLayout {
        switch kind {
        case .compact:    return .compact
        case .tenkeyless: return .tenkeyless
        case .fullSize:   return .fullSize
        }
    }

    /// Pick a sensible default for a detected device.
    /// USB externals default to TKL (safest); no device → TKL.
    public static func suggested(for device: KeyboardDevice?) -> HUDLayout {
        guard let device else { return .tenkeyless }
        if device.vendorID == 0x1532 { return .tenkeyless } // Razer — TKL until confirmed
        if device.transport == .internalKeyboard { return .compact }
        return .tenkeyless
    }
}

// MARK: - Presets

public extension HUDLayout {

    // MARK: Compact (letters + modifiers only)
    static let compact = HUDLayout(
        kind: .compact,
        rows: [
            [
                HUDKey("Q", keyCode: 12), HUDKey("W", keyCode: 13),
                HUDKey("E", keyCode: 14), HUDKey("R", keyCode: 15),
                HUDKey("T", keyCode: 17), HUDKey("Y", keyCode: 16),
                HUDKey("U", keyCode: 32), HUDKey("I", keyCode: 34),
                HUDKey("O", keyCode: 31), HUDKey("P", keyCode: 35),
                HUDKey("delete", keyCode: 51, width: 1.5)
            ],
            [
                HUDKey("A", keyCode: 0), HUDKey("S", keyCode: 1),
                HUDKey("D", keyCode: 2), HUDKey("F", keyCode: 3),
                HUDKey("G", keyCode: 5), HUDKey("H", keyCode: 4),
                HUDKey("J", keyCode: 38), HUDKey("K", keyCode: 40),
                HUDKey("L", keyCode: 37), HUDKey("return", keyCode: 36, width: 1.7)
            ],
            [
                HUDKey("shift", modifier: .shift, width: 1.7),
                HUDKey("Z", keyCode: 6), HUDKey("X", keyCode: 7),
                HUDKey("C", keyCode: 8), HUDKey("V", keyCode: 9),
                HUDKey("B", keyCode: 11), HUDKey("N", keyCode: 45),
                HUDKey("M", keyCode: 46), HUDKey("shift", modifier: .shift, width: 1.7)
            ],
            [
                HUDKey("control", modifier: .control, width: 1.4),
                HUDKey("option", modifier: .option, width: 1.4),
                HUDKey("command", modifier: .command, width: 1.4),
                HUDKey("space", keyCode: 49, width: 4.5),
                HUDKey("command", modifier: .command, width: 1.4)
            ]
        ]
    )

    // MARK: TKL (tenkeyless — function row + full alpha + arrows)
    static let tenkeyless = HUDLayout(
        kind: .tenkeyless,
        rows: [
            // Function row
            [
                HUDKey("esc", keyCode: 53, width: 1.4),
                HUDKey("F1", keyCode: 122), HUDKey("F2", keyCode: 120),
                HUDKey("F3", keyCode: 99), HUDKey("F4", keyCode: 118),
                HUDKey("F5", keyCode: 96), HUDKey("F6", keyCode: 97),
                HUDKey("F7", keyCode: 98), HUDKey("F8", keyCode: 100),
                HUDKey("F9", keyCode: 101), HUDKey("F10", keyCode: 109),
                HUDKey("F11", keyCode: 103), HUDKey("F12", keyCode: 111),
                HUDKey("⌫", keyCode: 51)
            ],
            // Number row
            [
                HUDKey("`", secondary: "~", keyCode: 50),
                HUDKey("1", secondary: "!", keyCode: 18),
                HUDKey("2", secondary: "@", keyCode: 19),
                HUDKey("3", secondary: "#", keyCode: 20),
                HUDKey("4", secondary: "$", keyCode: 21),
                HUDKey("5", secondary: "%", keyCode: 23),
                HUDKey("6", secondary: "^", keyCode: 22),
                HUDKey("7", secondary: "&", keyCode: 26),
                HUDKey("8", secondary: "*", keyCode: 28),
                HUDKey("9", secondary: "(", keyCode: 25),
                HUDKey("0", secondary: ")", keyCode: 29),
                HUDKey("-", secondary: "_", keyCode: 27),
                HUDKey("=", secondary: "+", keyCode: 24),
                HUDKey("delete", keyCode: 51, width: 1.6)
            ],
            // QWERTY
            [
                HUDKey("tab", keyCode: 48, width: 1.5),
                HUDKey("Q", keyCode: 12), HUDKey("W", keyCode: 13),
                HUDKey("E", keyCode: 14), HUDKey("R", keyCode: 15),
                HUDKey("T", keyCode: 17), HUDKey("Y", keyCode: 16),
                HUDKey("U", keyCode: 32), HUDKey("I", keyCode: 34),
                HUDKey("O", keyCode: 31), HUDKey("P", keyCode: 35),
                HUDKey("[", secondary: "{", keyCode: 33),
                HUDKey("]", secondary: "}", keyCode: 30),
                HUDKey("\\", secondary: "|", keyCode: 42, width: 1.1)
            ],
            // Home row
            [
                HUDKey("caps", modifier: .capsLock, width: 1.8),
                HUDKey("A", keyCode: 0), HUDKey("S", keyCode: 1),
                HUDKey("D", keyCode: 2), HUDKey("F", keyCode: 3),
                HUDKey("G", keyCode: 5), HUDKey("H", keyCode: 4),
                HUDKey("J", keyCode: 38), HUDKey("K", keyCode: 40),
                HUDKey("L", keyCode: 37),
                HUDKey(";", secondary: ":", keyCode: 41),
                HUDKey("'", secondary: "\"", keyCode: 39),
                HUDKey("return", keyCode: 36, width: 1.8)
            ],
            // Shift row
            [
                HUDKey("shift", modifier: .shift, width: 2.3),
                HUDKey("Z", keyCode: 6), HUDKey("X", keyCode: 7),
                HUDKey("C", keyCode: 8), HUDKey("V", keyCode: 9),
                HUDKey("B", keyCode: 11), HUDKey("N", keyCode: 45),
                HUDKey("M", keyCode: 46),
                HUDKey(",", secondary: "<", keyCode: 43),
                HUDKey(".", secondary: ">", keyCode: 47),
                HUDKey("/", secondary: "?", keyCode: 44),
                HUDKey("shift", modifier: .shift, width: 2.3)
            ],
            // Bottom row + arrows
            [
                HUDKey("fn", modifier: .function, width: 1.1),
                HUDKey("ctrl", modifier: .control, width: 1.1),
                HUDKey("opt", modifier: .option, width: 1.1),
                HUDKey("cmd", modifier: .command, width: 1.3),
                HUDKey("space", keyCode: 49, width: 5.2),
                HUDKey("cmd", modifier: .command, width: 1.3),
                HUDKey("opt", modifier: .option, width: 1.1),
                HUDKey("◀", keyCode: 123, width: 0.9),
                HUDKey("▼", keyCode: 125, width: 0.9),
                HUDKey("▲", keyCode: 126, width: 0.9),
                HUDKey("▶", keyCode: 124, width: 0.9)
            ]
        ]
    )

    // MARK: Full (TKL + nav cluster + numpad)
    //
    // Rendered as three side-by-side column groups in KeyboardHUDView:
    //   [main block]  [nav cluster]  [numpad]
    // The `rows` field holds the main block. `navRows` and `numpadRows` hold
    // the flanking blocks, rendered at the same key unit size.
    static let fullSize: HUDLayout = {
        var layout = tenkeyless
        layout = HUDLayout(
            kind: .fullSize,
            rows: tenkeyless.rows,
            navRows: [
                // Row 0: function-row height spacer (aligns with F-row)
                [HUDKey("", isSpacer: true)],
                // Row 1: Print Scr / Scroll Lk / Pause
                [HUDKey("Prt Sc", keyCode: 105), HUDKey("Scrl Lk", keyCode: 107), HUDKey("Pause", keyCode: 113)],
                // Row 2: Insert / Home / Page Up
                [HUDKey("Insert", keyCode: 114), HUDKey("Home", keyCode: 115), HUDKey("Pg Up", keyCode: 116)],
                // Row 3: Delete / End / Page Down
                [HUDKey("Del", keyCode: 117), HUDKey("End", keyCode: 119), HUDKey("Pg Dn", keyCode: 121)],
                // Row 4: blank row
                [HUDKey("", isSpacer: true)],
                // Row 5: arrow cluster (same as TKL bottom)
                [
                    HUDKey("", isSpacer: true),
                    HUDKey("◀", keyCode: 123), HUDKey("▼", keyCode: 125),
                    HUDKey("▲", keyCode: 126), HUDKey("▶", keyCode: 124)
                ]
            ],
            numpadRows: [
                // Row 0: Num Lock / / / * / -
                [
                    HUDKey("Num Lk", keyCode: 71), HUDKey("/", secondary: nil, keyCode: 75),
                    HUDKey("*", secondary: nil, keyCode: 67), HUDKey("-", secondary: nil, keyCode: 78)
                ],
                // Row 1: 7 / 8 / 9 / + (tall)
                [
                    HUDKey("7", keyCode: 89), HUDKey("8", keyCode: 91),
                    HUDKey("9", keyCode: 92), HUDKey("+", keyCode: 69, height: 2.0)
                ],
                // Row 2: 4 / 5 / 6
                [HUDKey("4", keyCode: 86), HUDKey("5", keyCode: 87), HUDKey("6", keyCode: 88)],
                // Row 3: 1 / 2 / 3 / Enter (tall)
                [
                    HUDKey("1", keyCode: 83), HUDKey("2", keyCode: 84),
                    HUDKey("3", keyCode: 85), HUDKey("Enter", keyCode: 76, height: 2.0)
                ],
                // Row 4: 0 (wide) / .
                [HUDKey("0", keyCode: 82, width: 2.0), HUDKey(".", keyCode: 65)]
            ]
        )
        return layout
    }()
}
