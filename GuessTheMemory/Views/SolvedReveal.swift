//
//  SolvedReveal.swift
//  GuessTheMemory
//

import CoreLocation
import SwiftUI

/// The payoff screen: the photo whole again, when and where it was taken, and the
/// result to keep or pass on.
struct SolvedReveal: View {
    let onDone: () -> Void

    @State private var model: SolvedRevealViewModel

    init(mode: GameMode,
         photo: DailyPhoto,
         moves: Int,
         seconds: TimeInterval,
         peeks: Int,
         onDone: @escaping () -> Void) {
        self.onDone = onDone
        _model = State(initialValue: SolvedRevealViewModel(mode: mode, photo: photo,
                                                           moves: moves, seconds: seconds,
                                                           peeks: peeks))
    }

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Palette.background.opacity(0.94))
                .background(.ultraThinMaterial)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    Image(uiImage: model.photo.image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 280)
                        .clipShape(.rect(cornerRadius: 18))
                        .shadow(radius: 14, y: 6)

                    reveal
                    stats
                    actions
                }
                .padding(28)
                .frame(maxWidth: .infinity)
            }
        }
        .task { await model.load() }
    }

    private var reveal: some View {
        VStack(spacing: 6) {
            Text("Solved")
                .font(.largeTitle.bold())
                .foregroundStyle(Palette.ink)

            if let yearsAgoText = model.yearsAgoText {
                Text(yearsAgoText)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Palette.accent)
            }
            if let takenText = model.takenText {
                Text(takenText)
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSoft)
            }
            if let placeName = model.placeName {
                Label(placeName, systemImage: "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSoft)
            }
            if let giftFromText = model.giftFromText {
                Text(giftFromText)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Palette.accent)
            }
            if let giftMessage = model.giftMessage {
                Text(giftMessage)
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .raisedCard(fill: Palette.surface, edge: Palette.surfaceEdge, radius: 14, depth: 4)
                    .padding(.top, 6)
            }
        }
        .multilineTextAlignment(.center)
    }



    private var stats: some View {
        HStack(spacing: 24) {
            stat("\(model.moves)", model.moves == 1 ? "move" : "moves")
            stat(model.timeText, "time")
            if model.showsPeeks {
                stat("\(model.peeks)", model.peeks == 1 ? "peek" : "peeks")
            }
        }
        .padding(.vertical, 4)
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

    private var actions: some View {
        VStack(spacing: 12) {
            // The share sheet's own "Save Image" covers keeping a copy, so there is no
            // separate save button to get out of step with it.
            ShareLink(item: Image(uiImage: model.photo.image),
                      preview: SharePreview(model.sharePhotoTitle,
                                            image: Image(uiImage: model.photo.image))) {
                Label("Share Photo", systemImage: "photo")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(Palette.ink)

            if let resultCard = model.resultCard {
                ShareLink(item: resultCard,
                          preview: SharePreview("My result", image: resultCard)) {
                    Label("Share Result", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Palette.ink)
            }

            Button(action: onDone) {
                Text("Done")
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Palette.onAccent)
            }
            .buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
    }
}

#Preview("Daily — library photo") {
    SolvedReveal(mode: .daily(day: DailyPuzzle.today),
                 photo: DailyPhoto(image: DefaultPuzzleImage.make(),
                                   creationDate: Calendar.current.date(byAdding: .year, value: -4, to: .now),
                                   location: CLLocation(latitude: 37.8199, longitude: -122.4783),
                                   source: .photoLibrary),
                 moves: 42,
                 seconds: 137,
                 peeks: 2,
                 onDone: {})
}

#Preview("Free play — built-in") {
    SolvedReveal(mode: .freePlay,
                 photo: DailyPhoto(image: DefaultPuzzleImage.make(),
                                   source: .builtIn(reason: .noMemories)),
                 moves: 1,
                 seconds: 58,
                 peeks: 0,
                 onDone: {})
}
