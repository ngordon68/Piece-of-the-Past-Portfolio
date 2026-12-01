//
//  SolvedRevealViewModel.swift
//  GuessTheMemory
//

import SwiftUI

/// Works out what the reveal can truthfully say about a photo, and renders the
/// shareable card.
@Observable
@MainActor
final class SolvedRevealViewModel {
    let mode: GameMode
    let photo: DailyPhoto
    let moves: Int
    let seconds: TimeInterval
    let peeks: Int

    private(set) var placeName: String?
    private(set) var resultCard: Image?

    init(mode: GameMode, photo: DailyPhoto, moves: Int, seconds: TimeInterval, peeks: Int) {
        self.mode = mode
        self.photo = photo
        self.moves = moves
        self.seconds = seconds
        self.peeks = peeks
    }

    var yearsAgoText: String? {
        guard photo.isFromLibrary, let day = mode.day,
              let years = DailyPuzzle.yearsAgo(creationDate: photo.creationDate, day: day) else { return nil }
        return years == 1 ? "1 year ago today" : "\(years) years ago today"
    }

    var takenText: String? {
        guard photo.isFromLibrary, let taken = photo.creationDate else { return nil }
        return taken.formatted(.dateTime.month(.wide).day().year())
    }

    /// Who sent a gifted puzzle and what they wrote, shown once it's been earned.
    var giftFromText: String? {
        guard case .gift(let from, _) = mode else { return nil }
        return from.map { "From \($0)" }
    }

    var giftMessage: String? {
        guard case .gift(_, let message) = mode else { return nil }
        return message
    }

    /// A gift has no peeks to count, so the stat would only ever read zero.
    var showsPeeks: Bool { mode.isRationed && !mode.isGift }

    var sharePhotoTitle: String { yearsAgoText ?? "A memory" }

    var timeText: String { DailyPuzzle.formatted(seconds: seconds) }

    /// The place line simply doesn't appear if there is no location on the photo or
    /// the lookup fails, rather than showing an apology for it.
    func load() async {
        placeName = await DailyPuzzle.placeName(for: photo.location)
        resultCard = renderResultCard()
    }

    /// The shareable card carries the photo the player just put back together, so a
    /// post shows the memory and not only the numbers. The place name is left off on
    /// purpose: it's fine on screen, but shouldn't go public without a second thought.
    private func renderResultCard() -> Image? {
        let renderer = ImageRenderer(content: ResultCard(mode: mode,
                                                         moves: moves,
                                                         seconds: seconds,
                                                         peeks: peeks,
                                                         photo: photo.image,
                                                         caption: yearsAgoText))
        renderer.scale = 3
        guard let rendered = renderer.uiImage else { return nil }
        #if DEBUG
        ScreenshotMode.exportShareCard(rendered)
        #endif
        return Image(uiImage: rendered)
    }
}
