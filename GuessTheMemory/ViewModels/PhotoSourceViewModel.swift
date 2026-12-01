//
//  PhotoSourceViewModel.swift
//  GuessTheMemory
//

import Photos
import PhotosUI
import SwiftUI

/// Holds the pending album selection until the player saves it.
@Observable
@MainActor
final class PhotoSourceViewModel {
    private(set) var albums: [PhotoAlbum] = []
    private(set) var isLoading = true

    var useEntireLibrary = true
    var selected: Set<String> = []

    private let store: PhotoSourceStore

    init(store: PhotoSourceStore? = nil) {
        self.store = store ?? .shared
    }

    var isLimitedAccess: Bool { DailyPuzzle.authorizationStatus == .limited }

    /// Picking "specific albums" and then picking none would leave nothing to play.
    var canSave: Bool { useEntireLibrary || !selected.isEmpty }

    func load() {
        useEntireLibrary = store.source.isEntireLibrary
        selected = store.source.albumIDs
        albums = store.availableAlbums()
        // A chosen album that has since been deleted shouldn't linger as a ghost.
        selected.formIntersection(Set(albums.map(\.id)))
        isLoading = false
    }

    func isOn(_ album: PhotoAlbum) -> Bool {
        !useEntireLibrary && selected.contains(album.id)
    }

    func toggle(_ album: PhotoAlbum) {
        useEntireLibrary = false
        if selected.contains(album.id) {
            selected.remove(album.id)
        } else {
            selected.insert(album.id)
        }
    }

    func chooseEntireLibrary() {
        useEntireLibrary = true
    }

    func save() {
        store.choose(useEntireLibrary ? .entireLibrary : .albums(selected))
    }

    func presentSystemPicker() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.keyWindow?.rootViewController else { return }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: top)
    }
}
