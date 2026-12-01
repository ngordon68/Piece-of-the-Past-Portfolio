//
//  MainMenuView.swift
//  GuessTheMemory
//

import PhotosUI
import SwiftUI
import UIKit

struct MainMenuView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = MainMenuViewModel()
    /// Lets the menu fill the screen inside its scroll view, so the spacers still centre it.
    @State private var viewportHeight: CGFloat = 0

    var body: some View {
        @Bindable var model = model

        NavigationStack {
            // Scrolls only when it has to — at the largest text sizes the menu is
            // taller than the screen, and text should wrap rather than truncate.
            ScrollView {
                VStack(spacing: 24) {
                    // Small text can't sit on the grain and stay readable, so the week
                    // gets its own paper card on the table.
                    VStack(spacing: 10) {
                        streakSummary
                        WeekStrip(today: model.today, isSolved: model.isSolved)
                    }
                    .padding(.vertical, 14)
                    .padding(.horizontal, 8)
                    .raisedCard(fill: Palette.surface, edge: Palette.surfaceEdge)
                    .padding(.top, 8)

                    Spacer(minLength: 0)
                    hero
                    VStack(spacing: 16) {
                        dailyCard
                        freePlayCard
                        sendPuzzleCard
                    }
                    if let fallback = model.fallback {
                        notice(fallback)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity)
                .frame(minHeight: viewportHeight)
            }
            .scrollBounceBehavior(.basedOnSize)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewportHeight = $0 }
            .background(TableBackground().ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        model.openPhotoSource()
                    } label: {
                        Label("Choose your memories", systemImage: "photo.on.rectangle.angled")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.showingCalendar = true
                    } label: {
                        Label("Past puzzles", systemImage: "calendar")
                    }
                }
            }
            .navigationDestination(item: $model.route) { route in
                // Keyed on the route so a gift opened mid-game gets a fresh board
                // rather than inheriting the one already on screen.
                GameView(mode: route.mode, photo: route.photo)
                    .id(route.id)
            }
            .fullScreenCover(isPresented: Binding(get: { model.loading != nil },
                                                  set: { if !$0 { model.openLoadedPuzzle() } })) {
                if let loading = model.loading {
                    // The animation paints no background of its own, so the ground
                    // stays the app's own paper rather than a near-match of it.
                    ZStack {
                        TableBackground().ignoresSafeArea()
                        JigsawLoadingView(status: loading.status,
                                          isReady: loading.isReady,
                                          showsBackground: false) {
                            model.openLoadedPuzzle()
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $model.showingOnboarding,
                             onDismiss: model.onboardingDismissed) {
                OnboardingView { model.onboardingFinished() }
            }
            .sheet(isPresented: $model.showingExplainer) {
                PermissionExplainer {
                    Task { await model.explainerAccepted() }
                } onSkip: {
                    Task { await model.explainerSkipped() }
                }
                .interactiveDismissDisabled(model.isFirstRun)
            }
            .sheet(isPresented: $model.showingPhotoSource) {
                PhotoSourceView { model.photoSourceSaved() }
                    .interactiveDismissDisabled(model.isFirstRun)
            }
            .fullScreenCover(item: $model.reveal) { reveal in
                SolvedReveal(mode: .daily(day: reveal.result.day),
                             photo: reveal.photo,
                             moves: reveal.result.moves,
                             seconds: reveal.result.seconds,
                             peeks: reveal.result.peeks) {
                    model.reveal = nil
                }
            }
            .alert("Photo unavailable", isPresented: $model.showingPhotoMissing) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Today's photo is no longer in your library, or the app can no longer see it.")
            }
            .alert("Can't open this puzzle", isPresented: $model.showingSharedPuzzleError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The file may be damaged, or it was made by a newer version of the app.")
            }
            .sheet(isPresented: $model.showingCalendar) {
                DailyCalendarView()
            }
            .photosPicker(isPresented: $model.showingSendPicker,
                          selection: $model.sendItem,
                          matching: .images)
            .sheet(item: $model.photoToSend) { photo in
                SendPuzzleView(image: photo.image)
            }
            .sheet(isPresented: $model.showingPaywall) {
                FreePlayPaywall {
                    model.freePlayUnlocked()
                } onClose: {
                    model.showingPaywall = false
                }
            }
        }
        .onOpenURL { url in
            model.openSharedPuzzle(at: url)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.refreshToday()
                Task { await model.refreshReminders() }
            }
        }
        .onChange(of: model.route) { _, route in
            if route == nil {
                Task { await model.puzzleClosed() }
            }
        }
        .task(id: model.today) {
            await model.awaitNextReset()
        }
        .task {
            await model.refreshPurchases()
        }
        .task(id: model.sendItem) {
            await model.loadPhotoToSend()
        }
        #if DEBUG
        .task {
            // Screenshot runs go straight to their screen, never the intro.
            if ScreenshotMode.scene != nil {
                ScreenshotMode.open(in: model)
            } else {
                model.showOnboardingIfNeeded()
            }
        }
        #else
        .task { model.showOnboardingIfNeeded() }
        #endif
    }

    // MARK: - Streak

    /// The streak headline, sitting over the week strip that earned it.
    private var streakSummary: some View {
        Group {
            if model.streak.length > 0 {
                HStack(spacing: 6) {
                    Text("🔥")
                        .font(.title3)
                    Text("\(model.streak.length)")
                        .font(.title2.bold())
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(model.streakAccessibilityLabel)
            }
        }
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(spacing: 14) {
            DefaultPuzzleArtwork()
                .frame(width: 150, height: 150)
                .clipShape(.rect(cornerRadius: 22))
                .overlay {
                    PuzzleGridOverlay()
                        .stroke(.white.opacity(0.55), lineWidth: 1)
                }
                .shadow(radius: 10, y: 4)

            VStack(spacing: 4) {
                Text(AppInfo.name)
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.tableInk)
                Text(AppInfo.tagline)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.tableInk)
            }
        }
    }

    // MARK: - Cards

    private var dailyCard: some View {
        Button {
            if model.isSolvedToday {
                Task { await model.openTodaysReveal() }
            } else {
                model.beginDaily()
            }
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.dailyTitle)
                        .font(.headline)
                    Text(model.dailySubtitle)
                        .font(.subheadline)
                    if model.isSolvedToday {
                        countdown
                    }
                }

                Spacer(minLength: 8)

                if model.isOpeningReveal {
                    ProgressView()
                } else {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(model.isSolvedToday ? AnyShapeStyle(Palette.inkFaint)
                                                             : AnyShapeStyle(Color.white))
                }
            }
            .foregroundStyle(model.isSolvedToday ? AnyShapeStyle(Palette.ink) : AnyShapeStyle(Color.white))
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .raisedCard(fill: dailyBackground,
                        edge: model.isSolvedToday ? Palette.surfaceEdge : Palette.accentEdge)
        }
        .buttonStyle(.plain)
        // One puzzle per day: once solved, the card reopens today's reveal rather
        // than the board.
        .disabled(model.isPreparingDaily || model.isOpeningReveal)
        .accessibilityHint(model.isSolvedToday ? "Shows today's memory again" : "")
    }

    /// Spent for the day, the card drops its colour and sits back as a result panel —
    /// dimmed white on a light gradient was too faint to read.
    private var dailyBackground: AnyShapeStyle {
        model.isSolvedToday ? AnyShapeStyle(Palette.surface) : AnyShapeStyle(Palette.sunset)
    }

    /// Ticks on its own, so the wait shortens without the menu having to redraw.
    private var countdown: some View {
        HStack(spacing: 0) {
            Text("Next puzzle in ")
            Text(model.nextReset, style: .relative)
        }
        .font(.footnote)
        .foregroundStyle(Palette.inkSoft)
        .padding(.top, 2)
    }

    private var freePlayCard: some View {
        Button {
            model.startFreePlay()
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Free Play")
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                    Text("Pick any photo, play as often as you like")
                        .font(.subheadline)
                        .foregroundStyle(Palette.inkSoft)
                }

                Spacer(minLength: 8)

                if model.isFreePlayLocked {
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill")
                        if let price = model.freePlayPrice {
                            Text(price)
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .accessibilityLabel("Locked")
                } else {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.inkFaint)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .raisedCard(fill: Palette.surface, edge: Palette.surfaceEdge)
        }
        .buttonStyle(.plain)
    }

    private var sendPuzzleCard: some View {
        Button {
            model.beginSendPuzzle()
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Send Puzzle")
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                    Text("Turn a photo into a puzzle for a friend to solve")
                        .font(.subheadline)
                        .foregroundStyle(Palette.inkSoft)
                }

                Spacer(minLength: 8)

                if model.isPreparingSend {
                    ProgressView()
                } else if model.isFreePlayLocked {
                    Image(systemName: "lock.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                        .accessibilityLabel("Locked")
                } else {
                    Image(systemName: "paperplane")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.inkFaint)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .raisedCard(fill: Palette.surface, edge: Palette.surfaceEdge)
        }
        .buttonStyle(.plain)
        .disabled(model.isPreparingSend)
        .accessibilityHint(model.isFreePlayLocked ? "Part of the Free Play unlock" : "Pick a photo to send")
    }

    private func notice(_ reason: DailyImageSource.FallbackReason) -> some View {
        VStack(spacing: 6) {
            Text(reason.message)
                .multilineTextAlignment(.center)
            if reason == .accessDenied, let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Open Settings", destination: url)
                    .fontWeight(.semibold)
            }
            if reason == .nothingInSelection {
                Button("Choose other albums") {
                    model.openPhotoSource()
                }
                .fontWeight(.semibold)
            }
        }
        .font(.footnote)
        .foregroundStyle(Palette.inkSoft)
        .padding(14)
        .frame(maxWidth: .infinity)
        .raisedCard(fill: Palette.surface, edge: Palette.surfaceEdge, radius: 14, depth: 4)
        .transition(.opacity)
    }
}

#Preview {
    MainMenuView()
}
