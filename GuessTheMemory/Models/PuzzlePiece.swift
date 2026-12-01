//
//  PuzzlePiece.swift
//  GuessTheMemory
//

import UIKit

/// A single puzzle piece. `id` is also the slot the piece belongs in when solved.
/// `image` carries a knob's worth of margin on every side so tabs have artwork to show.
struct PuzzlePiece: Identifiable {
    let id: Int
    let image: UIImage
    let edges: PieceEdges
}
