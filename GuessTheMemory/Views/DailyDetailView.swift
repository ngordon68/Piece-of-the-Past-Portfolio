//
//  DailyDetailView.swift
//  GuessTheMemory
//

import SwiftUI

/// One past day: the photo if it was solved, and what it scored. Read only.
struct DailyDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model: DailyDetailViewModel

    init(day: Int) {
        _model = State(initialValue: DailyDetailViewModel(day: day))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if model.isLoading {
                    JigsawLoadingView(status: "Opening this day…", showsBackground: false)
                        .transition(.opacity)
                }

                Group {
                    if let photo = model.photo, model.result != nil {
                        Image(uiImage: photo.image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(.rect(cornerRadius: 16))
                    } else if model.isLoading {
                        EmptyView()
                    } else if model.isPhotoMissing {
                        // Better to say so than to show a different photo in its place.
                        VStack(spacing: 10) {
                            Image(systemName: "photo.badge.exclamationmark")
                                .font(.largeTitle)
                                .foregroundStyle(Palette.inkFaint)
                            Text("This photo is no longer in your library")
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Palette.inkSoft)
                        }
                    } else if model.isSolved {
                        // Solved; the photo is still on its way.
                        EmptyView()
                    } else {
                        // A day that went unsolved keeps its photo. The reveal is the
                        // reward for playing, and it can no longer be claimed late.
                        VStack(spacing: 10) {
                            Image(systemName: "square.dashed")
                                .font(.largeTitle)
                                .foregroundStyle(Palette.inkFaint)
                            Text("This day went unsolved")
                                .foregroundStyle(Palette.inkSoft)
                        }
                    }
                }
                .frame(maxHeight: model.isLoading ? 0 : 280)

                if let result = model.result {
                    HStack(spacing: 24) {
                        stat("\(result.moves)", "moves")
                        stat(DailyPuzzle.formatted(seconds: result.seconds), "time")
                        stat("\(result.peeks)", result.peeks == 1 ? "peek" : "peeks")
                    }
                    if result.isReplay {
                        Text("Played after the day — not counted toward the streak.")
                            .font(.footnote)
                            .foregroundStyle(Palette.inkSoft)
                            .multilineTextAlignment(.center)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle(model.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await model.load() }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.bold())
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(Palette.inkSoft)
        }
    }
}
