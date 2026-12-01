//
//  GameView.swift
//  GuessTheMemory
//

import PhotosUI
import SwiftUI

struct GameView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: GameViewModel

    init(mode: GameMode, photo: DailyPhoto) {
        _model = State(initialValue: GameViewModel(mode: mode, photo: photo))
    }

    var body: some View {
        @Bindable var model = model

        VStack(spacing: 12) {
            statusBar
            PuzzleBoardView(game: model.game, isPeeking: model.isPeeking)
            controls
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TableBackground().ignoresSafeArea())
        .navigationTitle(model.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if model.mode.isFreePlay {
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(selection: $model.selectedItem, matching: .images) {
                        Label("Choose Photo", systemImage: "photo.on.rectangle")
                    }
                }
            }
        }
        .task { model.start() }
        .task(id: model.selectedItem) { await model.loadSelectedPhoto() }
        .onChange(of: model.game.slots) { _, _ in model.saveProgress() }
        .onChange(of: model.game.isSolved) { _, isSolved in model.recordResult(isSolved: isSolved) }
        // Only time spent on the board counts: the clock stops while the app is in
        // the background, and leaving the screen banks the time played so far.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: model.resume()
            case .background: model.pause()
            default: break
            }
        }
        .onDisappear { model.pause() }
        .overlay {
            if model.isLoadingPhoto {
                ZStack {
                    TableBackground().ignoresSafeArea()
                    JigsawLoadingView(status: "Cutting the pieces…", showsBackground: false)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.isLoadingPhoto)
        .overlay {
            if model.showsReveal {
                SolvedReveal(mode: model.mode,
                             photo: model.photo,
                             moves: model.game.moves,
                             seconds: model.elapsed,
                             peeks: model.game.peeksUsed) {
                    if model.done() { dismiss() }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: model.game.isSolved)
    }

    private var statusBar: some View {
        HStack {
            Label("\(model.game.moves) moves", systemImage: "arrow.left.arrow.right")
            Spacer()
            if model.game.endDate != nil {
                Label(DailyPuzzle.formatted(seconds: model.game.elapsed),
                      systemImage: "checkmark.seal.fill")
                    .foregroundStyle(Palette.sage)
            } else {
                Label {
                    Text(model.game.startDate, style: .timer)
                        .monospacedDigit()
                } icon: {
                    Image(systemName: "timer")
                }
            }
        }
        .font(.headline)
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .raisedCard(fill: Palette.surface, edge: Palette.surfaceEdge, radius: 14, depth: 4)
    }

    private var controls: some View {
        HStack(spacing: 16) {
            if model.showsPeek {
                Button {
                    model.togglePeek()
                } label: {
                    Label(model.peekTitle, systemImage: model.isPeeking ? "eye.slash" : "eye")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.raisedSecondary)
                .disabled(!model.canPeek)
            }

            // Shuffle is absent from a rationed game, not merely disabled: re-dealing
            // would reset moves and the timer and make the recorded result meaningless.
            if model.mode.isFreePlay {
                Button {
                    withAnimation(.spring) { model.shuffle() }
                } label: {
                    Label("Shuffle", systemImage: "shuffle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.raised)
            }
        }
    }
}

#Preview {
    NavigationStack {
        GameView(mode: .freePlay,
                 photo: DailyPhoto(image: DefaultPuzzleImage.make(),
                                   source: .builtIn(reason: .noMemories)))
    }
}
