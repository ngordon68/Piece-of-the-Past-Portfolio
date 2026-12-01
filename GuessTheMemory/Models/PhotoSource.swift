//
//  PhotoSource.swift
//  GuessTheMemory
//

import Foundation

/// Where the daily is allowed to draw from.
enum PhotoSource: Equatable {
    /// Everything the app can see. Still the whole library, but now chosen on purpose.
    case entireLibrary
    /// Only these albums, by `PHAssetCollection.localIdentifier`.
    case albums(Set<String>)

    var albumIDs: Set<String> {
        switch self {
        case .entireLibrary: []
        case .albums(let ids): ids
        }
    }

    var isEntireLibrary: Bool { self == .entireLibrary }
}

/// One album the player can pick.
struct PhotoAlbum: Identifiable, Equatable {
    let id: String
    let title: String
    let count: Int
}
