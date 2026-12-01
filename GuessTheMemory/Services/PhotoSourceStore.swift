//
//  PhotoSourceStore.swift
//  GuessTheMemory
//

import Photos
import SwiftUI

/// Remembers which photos the daily may use. Defaults to the whole library so an
/// existing player's dailies don't silently stop working, but `hasChosen` lets the app
/// ask once rather than assuming consent.
@Observable
@MainActor
final class PhotoSourceStore {
    static let shared = PhotoSourceStore()

    private(set) var source: PhotoSource = .entireLibrary
    /// False until the player has actually been asked.
    private(set) var hasChosen = false

    private let defaults: UserDefaults
    private let albumsKey = "photos.source.albums"
    private let chosenKey = "photos.source.chosen"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hasChosen = defaults.bool(forKey: chosenKey)
        let ids = defaults.stringArray(forKey: albumsKey) ?? []
        source = ids.isEmpty ? .entireLibrary : .albums(Set(ids))
    }

    func choose(_ source: PhotoSource) {
        self.source = source
        hasChosen = true
        defaults.set(Array(source.albumIDs), forKey: albumsKey)
        defaults.set(true, forKey: chosenKey)
        // The day's photo was picked under the old rules; it has to be picked again.
        DailyPuzzle.invalidateCache()
    }

    /// Albums worth offering: the ones the player built, plus Favourites. Empty albums
    /// are left out — picking one would only lead to a puzzle we can't make.
    func availableAlbums() -> [PhotoAlbum] {
        var albums: [PhotoAlbum] = []

        func collect(_ result: PHFetchResult<PHAssetCollection>) {
            result.enumerateObjects { collection, _, _ in
                let options = PHFetchOptions()
                options.includeHiddenAssets = false
                options.predicate = NSPredicate(format: "mediaType == %d",
                                                PHAssetMediaType.image.rawValue)
                let count = PHAsset.fetchAssets(in: collection, options: options).count
                guard count > 0, let title = collection.localizedTitle else { return }
                albums.append(PhotoAlbum(id: collection.localIdentifier,
                                         title: title,
                                         count: count))
            }
        }

        collect(PHAssetCollection.fetchAssetCollections(with: .smartAlbum,
                                                        subtype: .smartAlbumFavorites,
                                                        options: nil))
        collect(PHAssetCollection.fetchAssetCollections(with: .album,
                                                        subtype: .any,
                                                        options: nil))
        return albums.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    /// The chosen albums as fetchable collections, dropping any the player has since
    /// deleted in Photos.
    func selectedCollections() -> [PHAssetCollection] {
        let ids = source.albumIDs
        guard !ids.isEmpty else { return [] }
        let result = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: Array(ids),
                                                             options: nil)
        var collections: [PHAssetCollection] = []
        result.enumerateObjects { collection, _, _ in collections.append(collection) }
        return collections
    }
}
