//
//  PuzzleBoardView.swift
//  GuessTheMemory
//

import SwiftUI

/// Draws the puzzle grid. Tap two pieces to swap them, or drag a piece onto another.
struct PuzzleBoardView: View {
    let game: PuzzleGame
    let isPeeking: Bool

    @State private var selectedSlot: Int?
    @State private var draggingPieceID: Int?
    @State private var dragTranslation: CGSize = .zero

    private let columns = PuzzleGame.columns
    private let rows = PuzzleGame.rows

    var body: some View {
        GeometryReader { geo in
            // Outer pieces can still have a tab pointing outwards, so the grid is sized
            // to leave one knob of breathing room on each side.
            let overhang = 2 * JigsawPiece.knob
            let tile = min(geo.size.width / (CGFloat(columns) + overhang),
                           geo.size.height / (CGFloat(rows) + overhang))
            let boardSize = CGSize(width: tile * CGFloat(columns), height: tile * CGFloat(rows))

            ZStack(alignment: .topLeading) {
                ForEach(game.pieces) { piece in
                    pieceView(piece, tile: tile)
                }

                // Only peeking covers the board — once it's solved the interlocked
                // pieces are the reward, so they stay visible.
                if isPeeking, let image = game.puzzleImage {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: boardSize.width, height: boardSize.height)
                        .opacity(0.85)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }
            }
            .frame(width: boardSize.width, height: boardSize.height)
            .coordinateSpace(.named("board"))
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Palette.surfaceSunken)
                    .padding(-tile * JigsawPiece.knob)
                    // A mat laid on the table, not a hole cut into it.
                    .shadow(color: .black.opacity(0.3), radius: 6, y: 3)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut, value: game.isSolved)
            .animation(.easeInOut(duration: 0.2), value: isPeeking)
        }
    }

    private func pieceView(_ piece: PuzzlePiece, tile: CGFloat) -> some View {
        let slot = game.slot(of: piece.id)
        let isDragging = draggingPieceID == piece.id
        let center = CGPoint(x: (CGFloat(slot % columns) + 0.5) * tile,
                             y: (CGFloat(slot / columns) + 0.5) * tile)

        let shape = JigsawPiece(edges: piece.edges)
        let isSelected = selectedSlot == slot
        // The artwork was cut with a knob of margin on each side, so the piece draws
        // into a frame that much larger than its square body.
        let side = tile * (1 + 2 * JigsawPiece.knob)

        return Image(uiImage: piece.image)
            .resizable()
            .frame(width: side, height: side)
            .clipShape(shape)
            .overlay {
                shape.stroke(Palette.ink.opacity(0.28), lineWidth: 0.75)
            }
            .overlay {
                if isSelected {
                    shape.stroke(Palette.accent, lineWidth: 3)
                }
            }
            .scaleEffect(isDragging ? 1.12 : 1)
            // A piece always casts a little shadow, so scrambled pieces read as
            // separate things resting on the board rather than as one flat picture.
            .shadow(color: .black.opacity(isDragging ? 0.4 : 0.26),
                    radius: isDragging ? 10 : 1.5,
                    y: isDragging ? 6 : 1)
            .offset(isDragging ? dragTranslation : .zero)
            .position(center)
            .zIndex(isDragging ? 2 : (isSelected ? 1 : 0))
            .onTapGesture {
                handleTap(on: slot)
            }
            .gesture(
                DragGesture(minimumDistance: 5, coordinateSpace: .named("board"))
                    .onChanged { value in
                        // onChanged repeats for the whole drag; only the first one is
                        // the moment the piece leaves the board.
                        if draggingPieceID != piece.id {
                            draggingPieceID = piece.id
                            selectedSlot = nil
                            PieceFeedback.shared.play(.lift)
                        }
                        dragTranslation = value.translation
                    }
                    .onEnded { value in
                        let target = slotAt(value.location, tile: tile)
                        var didSwap = false
                        withAnimation(.spring(duration: 0.3)) {
                            if let target {
                                didSwap = game.swapSlots(slot, target)
                            }
                            draggingPieceID = nil
                            dragTranslation = .zero
                        }
                        // A piece dropped back where it started still gets set down.
                        PieceFeedback.shared.play(didSwap ? .place : .lift)
                    }
            )
            .accessibilityLabel("Piece \(piece.id + 1)")
            .accessibilityHint("Tap to select, then tap another piece to swap")
    }

    /// Tap-to-swap: first tap selects, second tap swaps with the selection.
    private func handleTap(on slot: Int) {
        guard !game.isSolved else { return }
        if let selected = selectedSlot {
            var didSwap = false
            withAnimation(.spring(duration: 0.3)) {
                didSwap = game.swapSlots(selected, slot)
            }
            selectedSlot = nil
            // Tapping the selected piece again just puts it back down.
            PieceFeedback.shared.play(didSwap ? .place : .lift)
        } else {
            selectedSlot = slot
            PieceFeedback.shared.play(.lift)
        }
    }

    /// Converts a point in board coordinates to a slot index, or nil if off the board.
    private func slotAt(_ point: CGPoint, tile: CGFloat) -> Int? {
        let column = Int(point.x / tile)
        let row = Int(point.y / tile)
        guard point.x >= 0, point.y >= 0, column < columns, row < rows else { return nil }
        return row * columns + column
    }
}

#Preview {
    NavigationStack {
        GameView(mode: .freePlay,
                 photo: DailyPhoto(image: DefaultPuzzleImage.make(),
                                   source: .builtIn(reason: .noMemories)))
    }
}
