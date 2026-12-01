//
//  Palette.swift
//  GuessTheMemory
//

import SwiftUI
import UIKit

/// The app's colours, in one place.
///
/// The feel we're after is a sun-faded photo album: warm paper, amber light, dusty
/// greens and plums — saturated enough to read as a game, aged enough to read as a
/// memory. Everything is defined as a light/dark pair so the whole app follows the
/// system appearance without any view having to think about it.
///
/// Every text colour clears WCAG AA (4.5:1, or 3:1 for icons and large text) against
/// each surface it's used on, in both appearances. Check the ratio before nudging one.
enum Palette {
    // Paper and ink
    static let background = pair(light: 0xF6F0E8, dark: 0x1B1512)
    static let surface = pair(light: 0xFDF9F4, dark: 0x272019)
    /// Recessed areas — the board the pieces rest on, calendar cells, progress tracks.
    static let surfaceSunken = pair(light: 0xEBE3D6, dark: 0x332A22)
    /// The solid band under a raised card. A colour, not a blur — that flat second
    /// tone is what gives the cards their pressable, game-like weight.
    static let surfaceEdge = pair(light: 0xE4D9C9, dark: 0x120E0C)
    static let ink = pair(light: 0x493B31, dark: 0xF2E9DC)
    static let inkSoft = pair(light: 0x6B5A4B, dark: 0xB8A898)
    /// Icons only (chevrons, empty states) — it's tuned for 3:1, not body text.
    static let inkFaint = pair(light: 0x8A7A6B, dark: 0x8E7F71)

    // Light and accent
    /// Terracotta — buttons, links, anything the player can act on.
    static let accent = pair(light: 0xA5532F, dark: 0xE08C62)
    /// Text and glyphs on an accent fill. Dark mode's accent is too bright for white.
    static let onAccent = pair(light: 0xFFFFFF, dark: 0x1F130C)
    /// The deep plum-maroon beneath the primary card.
    static let accentEdge = pair(light: 0x7B4A5B, dark: 0x53303C)
    /// Soft gold — highlights and completed days.
    static let amber = pair(light: 0xE1AF6F, dark: 0xEDC085)
    /// The deeper band beneath a raised amber mark.
    static let amberEdge = pair(light: 0xB8803F, dark: 0x9C6E38)
    /// Glyphs on amber — white on gold is too faint to read.
    static let onAmber = pair(light: 0x3A2414, dark: 0x3A2414)
    /// Dusty rose, where the sunset cools off.
    static let plum = pair(light: 0xA3676D, dark: 0xBE848A)
    /// Muted sage, for the rare "this went well" moment.
    static let sage = pair(light: 0x4F6B3F, dark: 0x9BB388)

    /// The primary card: burnt gold, through terracotta, to plum. Deep enough at every
    /// stop to carry white text.
    static var sunset: LinearGradient {
        LinearGradient(colors: [pair(light: 0xA65832, dark: 0x9C4F2A),
                                pair(light: 0xA5532F, dark: 0x91432F),
                                pair(light: 0x8E4A57, dark: 0x7A3C4C)],
                       startPoint: .leading, endPoint: .trailing)
    }

    // The table
    /// The only text colour allowed straight on the wood, and only for large or
    /// short text. Anything smaller or longer goes on a paper card. It clears 4.5:1
    /// against the darkest (light mode) or lightest (dark mode) spot on the table.
    static let tableInk = pair(light: 0x2A1C12, dark: 0xFAF3E8)

    /// Wood for the tabletop behind the play screens: pale maple by day, walnut by
    /// night. Grain, glow, sheen and shade are kept quiet so the table never fights
    /// the text — with every layer stacked, `tableInk` still clears 5.8:1.
    enum Wood {
        struct Tones {
            /// A few close shades, so neighbouring boards don't look cut from one log.
            let planks: [Color]
            let grain: Color
            let grainOpacity: ClosedRange<Double>
            let seam: Color
            /// Lamp light, pooled in the middle of the table.
            let glow: Color
            /// The fall-off towards the table's edges.
            let shade: Color
            /// The varnish's reflection.
            let sheen: Color
        }

        static let oak = Tones(
            planks: [Color(hex: 0xE6C69A), Color(hex: 0xE0BD8F), Color(hex: 0xEACDA4), Color(hex: 0xDEBC90)],
            grain: Color(hex: 0x8A5E34),
            grainOpacity: 0.06...0.16,
            seam: Color(hex: 0x9C7046),
            glow: Color(hex: 0xFFF1D8).opacity(0.30),
            shade: Color(hex: 0x5A3518).opacity(0.18),
            sheen: Color.white.opacity(0.16))

        static let walnut = Tones(
            planks: [Color(hex: 0x3E2618), Color(hex: 0x462C1D), Color(hex: 0x382214), Color(hex: 0x412819)],
            grain: Color(hex: 0x1E120A),
            grainOpacity: 0.08...0.24,
            seam: Color(hex: 0x170D07),
            glow: Color(hex: 0xE8A86A).opacity(0.08),
            shade: Color.black.opacity(0.40),
            sheen: Color(hex: 0xFFE0B8).opacity(0.05))
    }

    /// Colours for the built-in scene, kept beside the rest so the artwork ages with
    /// the app rather than drifting out of step with it.
    enum Artwork {
        static let skyHigh = Color(hex: 0x4A3358)
        static let skyMid = Color(hex: 0xA65A6B)
        static let skyLow = Color(hex: 0xD98E4F)
        static let skyGlow = Color(hex: 0xF0C880)

        static let sunCore = Color(hex: 0xFBEACB)
        static let sunMid = Color(hex: 0xEFB65F)
        static let sunEdge = Color(hex: 0xC97544)

        static let ridgeFar = Color(hex: 0x6B4463)
        static let ridgeFarDeep = Color(hex: 0x42304C)
        static let hillNear = Color(hex: 0x7E8E5C)
        static let hillMid = Color(hex: 0x566B45)
        static let hillDeep = Color(hex: 0x2E3D2A)

        static let waterHigh = Color(hex: 0x7FA8A4)
        static let waterLow = Color(hex: 0x3F6B70)

        static let foliage = Color(hex: 0x2B3C2A)
        static let sail = Color(hex: 0xF6EAD4)
        static let hull = Color(hex: 0xB8543C)
        static let star = Color(hex: 0xF7E9CE)
        static let title = Color(hex: 0xFBF2E2)
    }

    private static func pair(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension View {
    /// Lays a solid deeper band under a card so it reads as a physical, pressable
    /// object rather than a flat panel.
    func raisedCard(fill: some ShapeStyle,
                    edge: Color,
                    radius: CGFloat = 18,
                    depth: CGFloat = 6) -> some View {
        self
            .background(fill, in: .rect(cornerRadius: radius))
            .background {
                RoundedRectangle(cornerRadius: radius)
                    .fill(edge)
                    .offset(y: depth)
            }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(UIColor(hex: hex))
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}
