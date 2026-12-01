//
//  RaisedButtonStyle.swift
//  GuessTheMemory
//

import SwiftUI

/// A chunky, pressable button for controls that sit straight on the wood. The system
/// bordered styles are translucent, so the grain shows through and drags the label's
/// contrast down; these are solid, with the same raised edge as the menu cards.
struct RaisedButtonStyle: ButtonStyle {
    enum Kind {
        /// Terracotta, for the main action.
        case primary
        /// Paper, for everything else.
        case secondary
    }

    var kind: Kind = .primary

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let depth: CGFloat = configuration.isPressed ? 1 : 4

        configuration.label
            .font(.headline)
            .foregroundStyle(kind == .primary ? Palette.onAccent : Palette.ink)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 50)
            .raisedCard(fill: kind == .primary ? Palette.accent : Palette.surface,
                        edge: kind == .primary ? Palette.accentEdge : Palette.surfaceEdge,
                        radius: 14,
                        depth: depth)
            // Sink by the depth the edge loses, so the face moves and the base doesn't.
            .offset(y: 4 - depth)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == RaisedButtonStyle {
    static var raised: RaisedButtonStyle { RaisedButtonStyle() }
    static var raisedSecondary: RaisedButtonStyle { RaisedButtonStyle(kind: .secondary) }
}
