//
//  MainMenuViewModel.swift
//  GuessTheMemory
//

import Photos
import PhotosUI
import SwiftUI

/// Everything the menu needs to know and do. The view reads these properties and
/// forwards taps; it works out nothing for itself.
@Observable
@MainActor
final class MainMenuViewModel {
    /// A daily being fetched while the jigsaw animation plays over it.
    struct Loading {
        var mode: GameMode
        var status: String
        var photo: DailyPhoto?
        /// The animation resolves once the photo is actually in hand.
        var isReady: Bool { photo != nil }
    }

    /// A photo picked to send, waiting on the compose sheet.
    struct PhotoToSend: Identifiable {
        let id = UUID()
        var image: UIImage
    }

    /// Today's finished daily, reopened from the menu to see the memory again.
    struct Reveal: Identifiable {
        var result: DailyResult
        var photo: DailyPhoto
        var id: Int { result.day }
    }

    private let store: DailyStore
    private let photoSources: PhotoSourceStore
    private let purchases: PurchaseStore
    private let defaults: UserDefaults
    private let onboardedKey = "onboarding.completed"

    private(set) var today: Int
    private(set) var loading: Loading?
    private(set) var fallback: DailyImageSource.FallbackReason?

    /// True while today's photo is being fetched to reopen the reveal.
    private(set) var isOpeningReveal = false

    // Sheet and navigation state the view binds to directly.
    var route: GameRoute?
    var reveal: Reveal?
    /// Today's solved photo has since been deleted or hidden from the app.
    var showingPhotoMissing = false
    var showingExplainer = false
    var showingCalendar = false
    var showingPhotoSource = false
    var showingPaywall = false
    var showingOnboarding = false
    /// A puzzle file arrived that couldn't be read.
    var showingSharedPuzzleError = false
    var showingSendPicker = false
    var sendItem: PhotosPickerItem?
    var photoToSend: PhotoToSend?
    /// True while the picked photo is loaded and cut to the puzzle's square.
    private(set) var isPreparingSend = false
    /// Set while the explainer and source picker follow on from onboarding, so they
    /// return to the menu instead of starting a daily, and can't be swiped away.
    private(set) var isFirstRun = false

    /// Set when the source picker is shown as part of starting a daily, so saving a
    /// choice carries straight on into the puzzle.
    private var continuesToDaily = false

    /// Set when the paywall was opened from Send Puzzle, so unlocking carries on to
    /// picking a photo rather than into a Free Play game.
    private var continuesToSend = false

    /// Set as soon as a gift arrives — before the push lands — so a cold launch
    /// can't slip the intro in on top of it.
    private var hasOpenedGift = false

    /// Dependencies are resolved inside the initialiser rather than as default
    /// arguments: a default is evaluated at the call site, which is outside this
    /// class's actor and so can't reach a main-actor singleton.
    init(store: DailyStore? = nil,
         photoSources: PhotoSourceStore? = nil,
         purchases: PurchaseStore? = nil,
         defaults: UserDefaults = .standard) {
        self.store = store ?? .shared
        self.photoSources = photoSources ?? .shared
        self.purchases = purchases ?? .shared
        self.defaults = defaults
        today = DailyPuzzle.today
    }

    // MARK: - What the menu shows

    var todaysResult: DailyResult? { store.result(for: today) }
    var isSolvedToday: Bool { todaysResult != nil }
    var isResumable: Bool { store.progress(for: today) != nil }
    var isPreparingDaily: Bool { loading != nil }
    var streak: StreakState { store.streak(asOf: today) }

    func isSolved(_ day: Int) -> Bool { store.isSolved(day) }

    var streakText: String {
        streak.length == 1 ? "1 day streak" : "\(streak.length) day streak"
    }

    var streakAccessibilityLabel: String {
        streak.usingFreeze ? "\(streakText), one missed day forgiven this week" : streakText
    }

    var dailyTitle: String {
        isResumable && !isSolvedToday ? "Resume Today" : "Daily Play"
    }

    var dailySubtitle: String {
        if let todaysResult {
            "Solved in \(todaysResult.moves) moves · \(DailyPuzzle.formatted(seconds: todaysResult.seconds))"
        } else {
            DailyPuzzle.date(for: today).formatted(.dateTime.weekday(.wide).month(.wide).day())
        }
    }

    var nextReset: Date { DailyPuzzle.nextReset }

    var isFreePlayLocked: Bool { !purchases.ownsFreePlay }

    /// The App Store's localised price once it has loaded; nothing until then, rather
    /// than a guess that could be wrong in another storefront.
    var freePlayPrice: String? { purchases.freePlayPrice }

    // MARK: - Intents

    /// First launch: the intro pages, then on to choosing photos.
    func showOnboardingIfNeeded() {
        // Someone who installed the app to open a gift goes straight to it; the
        // intro waits for their next launch.
        guard !defaults.bool(forKey: onboardedKey), !hasOpenedGift else { return }
        showingOnboarding = true
    }

    func onboardingFinished() {
        defaults.set(true, forKey: onboardedKey)
        showingOnboarding = false
    }

    /// Runs once the onboarding cover has gone, so the next sheet doesn't collide
    /// with its dismissal.
    func onboardingDismissed() {
        guard defaults.bool(forKey: onboardedKey), !photoSources.hasChosen else { return }
        switch DailyPuzzle.authorizationStatus {
        case .notDetermined:
            isFirstRun = true
            showingExplainer = true
        case .authorized, .limited:
            isFirstRun = true
            continuesToDaily = false
            showingPhotoSource = true
        default:
            // Denied or restricted: there are no albums to offer.
            break
        }
    }

    /// Catch a rollover that happened while the app sat in the background.
    func refreshToday() {
        today = DailyPuzzle.today
    }

    /// Top the reminders back up whenever the player comes back, so they keep running
    /// a week ahead of the last visit.
    func refreshReminders() async {
        await DailyReminder.reschedule(store: store)
    }

    /// Back on the menu from a game. Having just finished today's puzzle, with the
    /// countdown to the next one in view, is the moment a reminder makes sense — so
    /// that's when we ask.
    func puzzleClosed() async {
        guard isSolvedToday else { return }
        await DailyReminder.requestAuthorizationIfNeeded(store: store)
    }

    /// Sleep until local midnight so the card turns over by itself if the player is
    /// still sitting on the menu.
    func awaitNextReset() async {
        let wait = nextReset.timeIntervalSinceNow
        guard wait > 0 else { return }
        try? await Task.sleep(for: .seconds(wait))
        refreshToday()
    }

    /// Explain before the system prompt the first time; after that go straight in.
    func beginDaily() {
        if DailyPuzzle.needsPermissionExplainer {
            showingExplainer = true
        } else {
            Task { await startDaily() }
        }
    }

    /// The daily is done for the day, but its memory isn't: reopen the reveal with
    /// the result as it was recorded. The photo is usually still cached from the solve.
    func openTodaysReveal() async {
        guard let result = todaysResult, !isOpeningReveal else { return }
        isOpeningReveal = true
        defer { isOpeningReveal = false }
        if let photo = await DailyPuzzle.photo(for: result) {
            reveal = Reveal(result: result, photo: photo)
        } else {
            showingPhotoMissing = true
        }
    }

    func startDaily() async {
        loading = Loading(mode: .daily(day: today), status: "Finding a day from your past…")

        let photo = await DailyPuzzle.photo(for: today)
        withAnimation {
            if case .builtIn(let reason) = photo.source {
                fallback = reason
            } else {
                fallback = nil
            }
        }

        // Handing the photo over flips the animation to its closing cycle; the status
        // tells the truth about whether we actually found one of their memories.
        loading?.photo = photo
        loading?.status = photo.isFromLibrary ? "Your memory is ready" : "Today's puzzle is ready"
    }

    /// Called when the pieces have finished snapping together.
    func openLoadedPuzzle() {
        guard let loading, let photo = loading.photo else { return }
        let mode = loading.mode
        self.loading = nil
        // Let the cover finish dismissing before pushing, so the two transitions
        // don't fight each other.
        Task { @MainActor in
            route = GameRoute(mode: mode, photo: photo)
        }
    }

    func refreshPurchases() async {
        await purchases.refresh()
    }

    func startFreePlay() {
        guard purchases.ownsFreePlay else {
            continuesToSend = false
            showingPaywall = true
            return
        }
        fallback = nil
        route = GameRoute(mode: .freePlay,
                          photo: DailyPhoto(image: DefaultPuzzleImage.make(),
                                            source: .builtIn(reason: .noMemories)))
    }

    func freePlayUnlocked() {
        showingPaywall = false
        let sending = continuesToSend
        continuesToSend = false
        // Let the sheet finish dismissing before pushing, as with the loading cover.
        Task { @MainActor in
            if sending {
                beginSendPuzzle()
            } else {
                startFreePlay()
            }
        }
    }

    /// Sending a puzzle is part of the Free Play unlock; opening one is free.
    func beginSendPuzzle() {
        guard purchases.ownsFreePlay else {
            continuesToSend = true
            showingPaywall = true
            return
        }
        sendItem = nil
        showingSendPicker = true
    }

    /// Cuts the picked photo to the square the board uses, so the compose sheet shows
    /// exactly the picture the friend will be putting back together.
    func loadPhotoToSend() async {
        guard let sendItem else { return }
        isPreparingSend = true
        defer { isPreparingSend = false }

        if let data = try? await sendItem.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
            let (cropped, _) = PuzzleSlicer.slice(image, columns: PuzzleGame.columns, rows: PuzzleGame.rows)
            photoToSend = PhotoToSend(image: cropped)
        }
        self.sendItem = nil
    }

    /// A puzzle file someone sent was opened. Free for anyone to solve — only sending
    /// sits behind the Free Play unlock. Whatever was on screen makes way for it.
    func openSharedPuzzle(at url: URL) {
        let puzzle = SharedPuzzle.read(from: url)
        removeInboxCopy(of: url)
        guard let puzzle, let image = puzzle.image else {
            showingSharedPuzzleError = true
            return
        }

        // Onboarding isn't marked done here, so it still shows on a later launch.
        hasOpenedGift = true
        showingOnboarding = false
        showingCalendar = false
        showingPaywall = false
        reveal = nil
        loading = nil
        let gift = GameRoute(mode: .gift(from: puzzle.senderName, message: puzzle.message),
                             photo: DailyPhoto(image: image, source: .shared))
        // Let anything being dismissed finish before pushing, as with the loading cover.
        Task { @MainActor in
            route = gift
        }
    }

    /// The system copies an opened file into our Documents/Inbox. Once it has been
    /// read there is no reason to keep it.
    private func removeInboxCopy(of url: URL) {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first,
              url.standardizedFileURL.path.hasPrefix(documents.standardizedFileURL.path) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    func openPhotoSource() {
        continuesToDaily = false
        showingPhotoSource = true
    }

    func explainerAccepted() async {
        showingExplainer = false
        // Only worth asking which albums if we were let in at all.
        if await DailyPuzzle.requestAccess() {
            continuesToDaily = !isFirstRun
            showingPhotoSource = true
        } else if isFirstRun {
            isFirstRun = false
        } else {
            await startDaily()
        }
    }

    func explainerSkipped() async {
        showingExplainer = false
        if isFirstRun {
            // Leave them on the menu; Daily Play will ask again.
            isFirstRun = false
        } else {
            await startDaily()
        }
    }

    func photoSourceSaved() {
        isFirstRun = false
        guard continuesToDaily else { return }
        continuesToDaily = false
        Task { await startDaily() }
    }
}
