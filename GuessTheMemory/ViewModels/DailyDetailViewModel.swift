//
//  DailyDetailViewModel.swift
//  GuessTheMemory
//

import SwiftUI

/// One past day, read only.
@Observable
@MainActor
final class DailyDetailViewModel {
    let day: Int

    private(set) var photo: DailyPhoto?
    private(set) var isLoading = false

    private let store: DailyStore

    init(day: Int, store: DailyStore? = nil) {
        self.day = day
        self.store = store ?? .shared
    }

    var result: DailyResult? { store.result(for: day) }
    var isSolved: Bool { result != nil }

    var title: String {
        DailyPuzzle.date(for: day).formatted(.dateTime.month(.wide).day().year())
    }

    /// Only a day that was actually solved shows its photo, so an unsolved one never
    /// touches the photo library at all.
    func load() async {
        guard let result else { return }
        isLoading = true
        photo = await DailyPuzzle.photo(for: result)
        hasLoaded = true
        withAnimation { isLoading = false }
    }

    /// Solved, but the photo it was solved with has since gone from the library.
    var isPhotoMissing: Bool { isSolved && hasLoaded && photo == nil }

    private var hasLoaded = false
}
