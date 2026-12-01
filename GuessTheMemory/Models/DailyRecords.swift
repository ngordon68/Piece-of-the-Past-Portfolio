//
//  DailyRecords.swift
//  GuessTheMemory
//

import Foundation

/// One finished daily.
struct DailyResult: Codable, Identifiable, Equatable {
    var day: Int
    var moves: Int
    var seconds: TimeInterval
    var peeks: Int
    var finished: Date
    /// A day played late from the calendar. Kept for history, but never feeds the
    /// streak — otherwise a quiet afternoon could rebuild weeks of it.
    var isReplay = false
    /// The photo that was actually solved. Nil for results recorded before this was
    /// kept, which can only be looked up again by choosing the day's photo afresh.
    var photo: PhotoReference?

    var id: Int { day }
}

/// Enough to find a solved day's photo again later, even after the player has
/// changed albums or added photos that would change what the day picks now.
enum PhotoReference: Codable, Equatable {
    /// A photo in the player's library, by `PHAsset.localIdentifier`.
    case library(id: String)
    /// The built-in scene, used when no memory could be found.
    case builtIn
}

/// A daily left unfinished, so re-entering resumes the same board rather than dealing
/// a fresh one.
struct DailyProgress: Codable, Equatable {
    var day: Int
    var slots: [Int]
    var moves: Int
    /// Seconds actually spent on the board. Stored instead of a start date so time
    /// spent away from the puzzle never counts against the player.
    var elapsed: TimeInterval
    var peeksUsed: Int

    init(day: Int, slots: [Int], moves: Int, elapsed: TimeInterval, peeksUsed: Int) {
        self.day = day
        self.slots = slots
        self.moves = moves
        self.elapsed = elapsed
        self.peeksUsed = peeksUsed
    }

    private enum CodingKeys: String, CodingKey {
        case day, slots, moves, elapsed, peeksUsed
    }

    /// Boards saved before `elapsed` existed carried only a start date, which can't
    /// tell play time from time away — they resume with the clock at zero.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        day = try container.decode(Int.self, forKey: .day)
        slots = try container.decode([Int].self, forKey: .slots)
        moves = try container.decode(Int.self, forKey: .moves)
        elapsed = try container.decodeIfPresent(TimeInterval.self, forKey: .elapsed) ?? 0
        peeksUsed = try container.decode(Int.self, forKey: .peeksUsed)
    }
}

/// How a streak currently stands.
struct StreakState: Equatable {
    var length = 0
    /// True when a missed day inside the streak is being forgiven right now.
    var usingFreeze = false
}
