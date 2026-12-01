//
//  AppInfo.swift
//  GuessTheMemory
//

import Foundation

/// The app's own name and voice, in one place. The Xcode target is still
/// `GuessTheMemory` — only the bundle display name and the on-screen copy changed —
/// so this is the single source of truth for what the player is told it's called.
enum AppInfo {
    static let name = "Piece of the Past"

    /// The mechanic is swapping, not sliding, and the point is the memory.
    static let tagline = "Piece together a day from your past."

    /// The name as the built-in artwork draws it, broken where it should wrap.
    static let artworkTitle = "Piece of\nthe Past"
}
