//
//  GameViewModel.swift
//  GuessTheMemory
//

import PhotosUI
import SwiftUI

/// Owns a game in progress: the board, the peek budget, and the bookkeeping that
/// turns a solve into a recorded result.
@Observable
@MainActor
final class GameViewModel {
    let mode: GameMode
    let game = PuzzleGame()

    private(set) var photo: DailyPhoto
    private(set) var isLoadingPhoto = false
    private(set) var revealDismissed = false

    var isPeeking = false
    var selectedItem: PhotosPickerItem?

    private let store: DailyStore
    private var hasRecorded = false

    init(mode: GameMode, photo: DailyPhoto, store: DailyStore? = nil) {
        self.mode = mode
        self.photo = photo
        self.store = store ?? .shared
    }

    // MARK: - What the screen shows

    var title: String {
        switch mode {
        case .daily: "Today's Puzzle"
        case .freePlay: "Free Play"
        case .gift(let from, _): from.map { "From \($0)" } ?? "A Memory for You"
        }
    }

    var peeksRemaining: Int { max(0, (mode.peekLimit ?? .max) - game.peeksUsed) }

    /// A gift hides the button outright rather than showing one that can never work.
    var showsPeek: Bool { mode.peekLimit != 0 }

    var canPeek: Bool { isPeeking || mode.peekLimit == nil || peeksRemaining > 0 }

    var peekTitle: String {
        if isPeeking {
            "Hide"
        } else if mode.peekLimit != nil {
            "Peek (\(peeksRemaining) left)"
        } else {
            "Peek"
        }
    }

    var elapsed: TimeInterval { game.elapsed }

    var showsReveal: Bool { game.isSolved && !revealDismissed }

    // MARK: - Intents

    /// Deals a new board, or puts back the one this day was left on.
    func start() {
        PieceFeedback.shared.prepare()
        guard game.pieces.isEmpty else { return }
        game.load(image: photo.image)

        guard mode.savesProgress, let day = mode.day,
              let saved = store.progress(for: day) else { return }
        game.restore(slots: saved.slots, moves: saved.moves,
                     elapsed: saved.elapsed, peeksUsed: saved.peeksUsed)
    }

    /// The player has stepped away — the app went to the background or the screen
    /// closed. Stop the clock and bank the play time so far.
    func pause() {
        game.pause()
        saveProgress()
    }

    func resume() {
        game.resume()
    }

    func togglePeek() {
        if isPeeking {
            isPeeking = false
        } else {
            if mode.peekLimit != nil {
                guard peeksRemaining > 0 else { return }
                game.recordPeek()
            }
            isPeeking = true
        }
        saveProgress()
    }

    func shuffle() {
        isPeeking = false
        revealDismissed = false
        game.shuffle()
    }

    func saveProgress() {
        guard mode.savesProgress, let day = mode.day, !game.isSolved else { return }
        store.saveProgress(day: day, slots: game.slots, moves: game.moves,
                           elapsed: game.elapsed, peeksUsed: game.peeksUsed)
    }

    func recordResult(isSolved: Bool) {
        guard isSolved, !hasRecorded, let day = mode.day, game.endDate != nil else { return }
        hasRecorded = true
        store.record(day: day,
                     moves: game.moves,
                     seconds: game.elapsed,
                     peeks: game.peeksUsed,
                     isReplay: false,
                     photo: photo.reference)
        // Today is done, so today's reminder would only nag.
        Task { await DailyReminder.reschedule(store: store) }
    }

    /// Free play stays put so another photo can be picked; a daily is done for the day.
    /// Returns whether the screen itself should close.
    func done() -> Bool {
        guard mode.isFreePlay else { return true }
        revealDismissed = true
        return false
    }

    func loadSelectedPhoto() async {
        guard mode.isFreePlay, let selectedItem else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }

        if let data = try? await selectedItem.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
            isPeeking = false
            revealDismissed = false
            photo = DailyPhoto(image: image, source: .photoLibrary)
            game.load(image: image)
        }
    }
}
