//
//  PuzzleGridOverlay.swift
//  GuessTheMemory
//

import SwiftUI

/// The puzzle's grid, drawn over the menu artwork as a hint of what the game does.
struct PuzzleGridOverlay: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for column in 1..<PuzzleGame.columns {
            let x = rect.width * CGFloat(column) / CGFloat(PuzzleGame.columns)
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
        }
        for row in 1..<PuzzleGame.rows {
            let y = rect.height * CGFloat(row) / CGFloat(PuzzleGame.rows)
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        return path
    }
}
