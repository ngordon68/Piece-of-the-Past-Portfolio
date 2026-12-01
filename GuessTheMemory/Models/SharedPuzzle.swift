//
//  SharedPuzzle.swift
//  GuessTheMemory
//

import CoreTransferable
import UIKit
import UniformTypeIdentifiers

extension UTType {
    /// A photo wrapped up as a puzzle. Declared in the target's exported types so
    /// Messages, AirDrop and Files hand it to us rather than showing the picture.
    nonisolated static let memoryPuzzle = UTType(exportedAs: "com.GuessTheMemory.puzzle")
}

/// A photo sent to someone else, who has to solve it before they get to see it.
///
/// The image travels inside our own file type rather than as a plain JPEG, so the
/// share sheet and the conversation it lands in have no thumbnail to give it away.
/// That keeps an honest player honest; it isn't meant to stop a determined one.
nonisolated struct SharedPuzzle: Codable, Sendable, Transferable {
    /// Bumped if the layout changes, so an older build can refuse what it can't read.
    static let currentVersion = 1

    var version = SharedPuzzle.currentVersion
    var imageData: Data
    var senderName: String?
    var message: String?

    var image: UIImage? { UIImage(data: imageData) }

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .memoryPuzzle)
            .suggestedFileName("A memory for you.memorypuzzle")
    }

    /// Re-encoding as JPEG also strips the original's metadata, so the file carries
    /// no location or capture details the sender didn't choose to pass on.
    static func imageData(from image: UIImage) -> Data? {
        image.jpegData(compressionQuality: 0.85)
    }

    /// Reads a puzzle file handed to the app by the system.
    static func read(from url: URL) -> SharedPuzzle? {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url),
              let puzzle = try? JSONDecoder().decode(SharedPuzzle.self, from: data),
              puzzle.version <= currentVersion,
              puzzle.image != nil else { return nil }
        return puzzle
    }
}
