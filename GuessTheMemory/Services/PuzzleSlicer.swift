//
//  PuzzleSlicer.swift
//  GuessTheMemory
//

import UIKit

enum PuzzleSlicer {
    /// Pixel size of each piece body after slicing. Sized for a 4-wide board on a Retina
    /// screen — a piece is roughly 95pt across, so 300px stays sharp at 3x.
    private static let tilePixels: CGFloat = 300

    /// How far a tab reaches past the body, in pixels. Every piece is cut with this
    /// margin on all four sides whether or not its edges use it, which keeps the piece
    /// images a uniform size and lets the view lay them out on a plain grid.
    private static var marginPixels: CGFloat { tilePixels * JigsawPiece.knob }

    /// Aspect-fills the image into a columns × rows grid and cuts it into overlapping
    /// squares. Redrawing first also normalizes the image orientation so cropping is correct.
    static func slice(_ image: UIImage, columns: Int, rows: Int) -> (UIImage, [UIImage]) {
        let target = CGSize(width: CGFloat(columns) * tilePixels, height: CGFloat(rows) * tilePixels)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1

        let normalized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            let scale = max(target.width / image.size.width, target.height / image.size.height)
            let drawSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let origin = CGPoint(x: (target.width - drawSize.width) / 2,
                                 y: (target.height - drawSize.height) / 2)
            image.draw(in: CGRect(origin: origin, size: drawSize))
        }

        let margin = marginPixels
        let pieceSide = tilePixels + 2 * margin
        format.opaque = false
        let pieceRenderer = UIGraphicsImageRenderer(size: CGSize(width: pieceSide, height: pieceSide),
                                                    format: format)

        var tiles: [UIImage] = []
        for row in 0..<rows {
            for column in 0..<columns {
                // Offsetting the whole image is what pads the outside pieces: anything
                // past the edge of the artwork simply lands outside the canvas.
                let x = margin - CGFloat(column) * tilePixels
                let y = margin - CGFloat(row) * tilePixels
                tiles.append(pieceRenderer.image { _ in
                    normalized.draw(at: CGPoint(x: x, y: y))
                })
            }
        }
        return (normalized, tiles)
    }
}
