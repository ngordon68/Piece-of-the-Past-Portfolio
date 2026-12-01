//
//  GameRoute.swift
//  GuessTheMemory
//

import Foundation
import UIKit

/// One trip into the puzzle. Identity is per-tap, so each start pushes a fresh game.
struct GameRoute: Identifiable, Hashable {
    let id = UUID()
    let mode: GameMode
    let photo: DailyPhoto

    static func == (lhs: GameRoute, rhs: GameRoute) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
