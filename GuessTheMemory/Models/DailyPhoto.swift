//
//  DailyPhoto.swift
//  GuessTheMemory
//

import CoreLocation
import UIKit

/// Where a daily puzzle's image came from.
enum DailyImageSource: Equatable {
    case photoLibrary
    case builtIn(reason: FallbackReason)
    /// Sent by someone else as a puzzle file.
    case shared

    /// Why we couldn't use one of the player's own memories.
    enum FallbackReason: Equatable {
        case accessDenied
        case noMemories
        case nothingInSelection

        var message: String {
            switch self {
            case .accessDenied:
                "Photo access is off, so today's puzzle uses the built-in scene."
            case .noMemories:
                "No photos in your library yet, so today's puzzle uses the built-in scene."
            case .nothingInSelection:
                "No photos in the albums you chose, so today's puzzle uses the built-in scene."
            }
        }
    }
}

/// The photo behind one daily puzzle, plus what we know about when and where it was taken.
struct DailyPhoto {
    var image: UIImage
    var creationDate: Date?
    var location: CLLocation?
    var source: DailyImageSource
    /// `PHAsset.localIdentifier` when the photo came from the library.
    var assetID: String?

    var isFromLibrary: Bool { source == .photoLibrary }

    /// How a result remembers this photo. Nil for a library image with no asset
    /// behind it, which there is no way to find again.
    var reference: PhotoReference? {
        switch source {
        case .builtIn: .builtIn
        case .photoLibrary: assetID.map { .library(id: $0) }
        case .shared: nil
        }
    }
}
