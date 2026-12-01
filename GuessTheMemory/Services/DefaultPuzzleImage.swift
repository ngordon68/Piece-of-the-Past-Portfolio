//
//  DefaultPuzzleImage.swift
//  GuessTheMemory
//

import SwiftUI
import UIKit

enum DefaultPuzzleImage {
    /// Renders the built-in artwork to a UIImage matching the puzzle's grid aspect ratio.
    @MainActor
    static func make() -> UIImage {
        let side: CGFloat = 800
        let size = CGSize(width: side * CGFloat(PuzzleGame.columns) / CGFloat(PuzzleGame.rows),
                          height: side)
        let renderer = ImageRenderer(content: DefaultPuzzleArtwork().frame(width: size.width,
                                                                          height: size.height))
        renderer.scale = 2
        return renderer.uiImage ?? UIImage()
    }
}
