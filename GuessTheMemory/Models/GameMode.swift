//
//  GameMode.swift
//  GuessTheMemory
//

import Foundation

/// How a game was started.
enum GameMode: Hashable {
    /// Today's puzzle. Rationed, resumable, and it feeds the streak.
    case daily(day: Int)
    /// Any photo, as often as the player likes.
    case freePlay
    /// A photo someone else sent, hidden until it's solved.
    case gift(from: String?, message: String?)

    var day: Int? {
        switch self {
        case .daily(let day): day
        case .freePlay, .gift: nil
        }
    }

    var isFreePlay: Bool { self == .freePlay }

    var isGift: Bool {
        if case .gift = self { true } else { false }
    }

    /// The daily rations peeks and hides Shuffle — the two ways a player could
    /// otherwise walk around the puzzle instead of solving it.
    var isRationed: Bool { !isFreePlay }

    /// A gift allows no peeks at all: a peek is the whole photo, and seeing it is
    /// the prize. Nil means unlimited.
    var peekLimit: Int? {
        switch self {
        case .daily: DailyPuzzle.maxPeeks
        case .freePlay: nil
        case .gift: 0
        }
    }

    /// Only the daily leaves a board to come back to.
    var savesProgress: Bool { day != nil }
}
