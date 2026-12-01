//
//  JigsawPiece.swift
//  GuessTheMemory
//

import SwiftUI

/// Which way each side of a piece bulges: `1` is a tab sticking out, `-1` a blank
/// cut in, `0` a flat outside edge of the puzzle.
struct PieceEdges: Equatable {
    var top = 0
    var right = 0
    var bottom = 0
    var left = 0

    /// Cuts a whole puzzle at once. Every interior seam is decided a single time and
    /// handed to both of its pieces with opposite signs, so a tab always meets a blank.
    static func grid(columns: Int, rows: Int) -> [PieceEdges] {
        // seam between (row, column) and the piece to its right / below it
        var vertical = Array(repeating: Array(repeating: 0, count: max(columns - 1, 0)), count: rows)
        var horizontal = Array(repeating: Array(repeating: 0, count: columns), count: max(rows - 1, 0))

        for row in 0..<rows {
            for column in 0..<max(columns - 1, 0) {
                vertical[row][column] = Bool.random() ? 1 : -1
            }
        }
        for row in 0..<max(rows - 1, 0) {
            for column in 0..<columns {
                horizontal[row][column] = Bool.random() ? 1 : -1
            }
        }

        var pieces: [PieceEdges] = []
        for row in 0..<rows {
            for column in 0..<columns {
                pieces.append(PieceEdges(
                    top: row == 0 ? 0 : -horizontal[row - 1][column],
                    right: column == columns - 1 ? 0 : vertical[row][column],
                    bottom: row == rows - 1 ? 0 : horizontal[row][column],
                    left: column == 0 ? 0 : -vertical[row][column - 1]
                ))
            }
        }
        return pieces
    }
}

/// The silhouette of one jigsaw piece.
///
/// The shape is drawn into a frame that is one knob taller and wider than the piece's
/// square body on every side, so a tab has somewhere to stick out. `knob` is that
/// overhang as a fraction of the body's edge, and is shared with `PuzzleSlicer` so the
/// sliced artwork carries the same margin.
struct JigsawPiece: Shape {
    static let knob: CGFloat = 0.2

    let edges: PieceEdges

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height) / (1 + 2 * Self.knob)
        let margin = side * Self.knob
        let body = CGRect(x: rect.minX + margin, y: rect.minY + margin, width: side, height: side)

        var path = Path()
        path.move(to: CGPoint(x: body.minX, y: body.minY))
        // Clockwise from the top-left corner; `normal` always points away from the body.
        addEdge(&path, to: CGPoint(x: body.maxX, y: body.minY),
                along: CGVector(dx: 1, dy: 0), normal: CGVector(dx: 0, dy: -1),
                direction: edges.top, length: side)
        addEdge(&path, to: CGPoint(x: body.maxX, y: body.maxY),
                along: CGVector(dx: 0, dy: 1), normal: CGVector(dx: 1, dy: 0),
                direction: edges.right, length: side)
        addEdge(&path, to: CGPoint(x: body.minX, y: body.maxY),
                along: CGVector(dx: -1, dy: 0), normal: CGVector(dx: 0, dy: 1),
                direction: edges.bottom, length: side)
        addEdge(&path, to: CGPoint(x: body.minX, y: body.minY),
                along: CGVector(dx: 0, dy: -1), normal: CGVector(dx: -1, dy: 0),
                direction: edges.left, length: side)
        path.closeSubpath()
        return path
    }

    /// Walks one side of the piece: flat, then a bulb, then flat. The control points
    /// deliberately overshoot backwards so the bulb pinches into a neck — that undercut
    /// is what reads as "jigsaw" rather than "bump".
    private func addEdge(_ path: inout Path, to end: CGPoint,
                         along: CGVector, normal: CGVector,
                         direction: Int, length: CGFloat) {
        guard direction != 0, let start = path.currentPoint else {
            path.addLine(to: end)
            return
        }

        let sign = CGFloat(direction)
        // `t` runs along the edge, `n` stands off it — both as fractions of the edge.
        func point(_ t: CGFloat, _ n: CGFloat) -> CGPoint {
            CGPoint(x: start.x + (along.dx * t + normal.dx * n * sign) * length,
                    y: start.y + (along.dy * t + normal.dy * n * sign) * length)
        }

        let knob = Self.knob
        path.addLine(to: point(0.40, 0))
        path.addCurve(to: point(0.50, knob),
                      control1: point(0.50, 0),
                      control2: point(0.33, knob))
        path.addCurve(to: point(0.60, 0),
                      control1: point(0.67, knob),
                      control2: point(0.50, 0))
        path.addLine(to: end)
    }
}
