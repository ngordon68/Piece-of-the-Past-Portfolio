//
//  SendPuzzleViewModel.swift
//  GuessTheMemory
//

import SwiftUI

/// Wraps a photo, a name and a note into a puzzle file for the share sheet.
@Observable
@MainActor
final class SendPuzzleViewModel {
    let image: UIImage

    var senderName: String {
        didSet { defaults.set(senderName, forKey: senderNameKey) }
    }
    var message = ""

    /// The share sheet's thumbnail is the built-in scene, never the photo itself —
    /// a preview of the photo would give the whole thing away in the conversation.
    let previewImage = Image(uiImage: DefaultPuzzleImage.make())

    /// Encoded once up front: the share link rebuilds its item as the player types,
    /// and re-compressing the photo on every keystroke would be wasted work.
    private let imageData: Data?
    private let defaults: UserDefaults
    private let senderNameKey = "gift.senderName"

    init(image: UIImage, defaults: UserDefaults = .standard) {
        self.image = image
        self.defaults = defaults
        imageData = SharedPuzzle.imageData(from: image)
        senderName = defaults.string(forKey: senderNameKey) ?? ""
    }

    /// Nil only if the photo couldn't be encoded, in which case there is nothing to send.
    var puzzle: SharedPuzzle? {
        guard let imageData else { return nil }
        return SharedPuzzle(imageData: imageData,
                            senderName: trimmed(senderName),
                            message: trimmed(message))
    }

    /// Travels beside the file, so someone without the app still knows what it is.
    var shareMessage: String {
        "I made you a puzzle in \(AppInfo.name). Solve it to see the photo!"
    }

    private func trimmed(_ text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
