//
//  PuzzleGame.swift
//  GuessTheMemory
//

import SwiftUI
import UIKit

/// Game state for a 16 piece (4 × 4) swap puzzle.
@Observable
@MainActor
final class PuzzleGame {
    static let columns = 4
    static let rows = 4
    static let pieceCount = columns * rows

    /// Pieces in their solved order (index == id).
    private(set) var pieces: [PuzzlePiece] = []
    /// `slots[pieceID]` is the slot the piece currently occupies.
    private(set) var slots: [Int] = []
    /// The cropped image the puzzle was cut from, used for peeking and the win screen.
    private(set) var puzzleImage: UIImage?
    private(set) var moves = 0
    /// When the clock would have started had the player never stepped away. Pushed
    /// forward on every resume, so `now - startDate` is always active play time and a
    /// live `Text(_, style: .timer)` can still be driven from it.
    private(set) var startDate = Date.now
    private(set) var endDate: Date?
    /// Set while the clock is stopped, e.g. while the app is in the background.
    private(set) var pausedAt: Date?
    /// Counted here rather than in the view so it survives a resumed daily.
    private(set) var peeksUsed = 0

    var isSolved: Bool {
        !slots.isEmpty && slots.enumerated().allSatisfy { $0.offset == $0.element }
    }

    /// Seconds of actual play, excluding any time spent paused.
    var elapsed: TimeInterval {
        (endDate ?? pausedAt ?? .now).timeIntervalSince(startDate)
    }

    /// Stops the clock. Does nothing once solved or if already paused.
    func pause() {
        guard pausedAt == nil, endDate == nil else { return }
        pausedAt = .now
    }

    /// Restarts the clock, skipping over the time spent paused.
    func resume() {
        guard let pausedAt else { return }
        startDate += Date.now.timeIntervalSince(pausedAt)
        self.pausedAt = nil
    }

    func slot(of pieceID: Int) -> Int {
        slots[pieceID]
    }

    /// Cuts the image into pieces and shuffles them.
    func load(image: UIImage) {
        let (cropped, tiles) = PuzzleSlicer.slice(image, columns: Self.columns, rows: Self.rows)
        let edges = PieceEdges.grid(columns: Self.columns, rows: Self.rows)
        puzzleImage = cropped
        pieces = tiles.enumerated().map {
            PuzzlePiece(id: $0.offset, image: $0.element, edges: edges[$0.offset])
        }
        shuffle()
    }

    /// Randomizes piece positions, guaranteeing the result isn't already solved.
    func shuffle() {
        guard !pieces.isEmpty else { return }
        repeat {
            slots = Array(0..<pieces.count).shuffled()
        } while isSolved
        moves = 0
        peeksUsed = 0
        startDate = .now
        endDate = nil
        pausedAt = nil
    }

    /// Puts a saved daily back exactly as it was left, with the clock picking up
    /// from the play time already banked.
    func restore(slots: [Int], moves: Int, elapsed: TimeInterval, peeksUsed: Int) {
        guard slots.count == pieces.count, Set(slots).count == pieces.count else { return }
        self.slots = slots
        self.moves = moves
        startDate = Date.now.addingTimeInterval(-max(0, elapsed))
        pausedAt = nil
        self.peeksUsed = peeksUsed
        endDate = isSolved ? .now : nil
    }

    func recordPeek() {
        peeksUsed += 1
    }

    /// Swaps whatever pieces occupy the two given slots.
    /// Returns whether the swap happened, which callers use to pick their feedback.
    @discardableResult
    func swapSlots(_ a: Int, _ b: Int) -> Bool {
        guard a != b, !isSolved,
              let pieceA = slots.firstIndex(of: a),
              let pieceB = slots.firstIndex(of: b) else { return false }
        slots[pieceA] = b
        slots[pieceB] = a
        moves += 1
        if isSolved {
            endDate = .now
        }
        return true
    }
}
