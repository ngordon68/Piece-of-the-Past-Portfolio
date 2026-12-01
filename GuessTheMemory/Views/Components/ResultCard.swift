//
//  ResultCard.swift
//  GuessTheMemory
//

import SwiftUI

/// The solved photo and how it went, rendered to an image for sharing.
struct ResultCard: View {
    let mode: GameMode
    let moves: Int
    let seconds: TimeInterval
    let peeks: Int
    /// The finished puzzle, laid on the card like a print.
    var photo: UIImage?
    /// A line under the photo, such as "4 years ago today".
    var caption: String?

    var body: some View {
        VStack(spacing: 10) {
            if let photo {
                VStack(spacing: 8) {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 360)
                        .clipShape(.rect(cornerRadius: 6))
                    if let caption {
                        Text(caption)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.ink)
                    }
                }
                .padding(10)
                .background(.white, in: .rect(cornerRadius: 10))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                .padding(.bottom, 8)
            }

            Text(AppInfo.name)
                .font(.headline)
                .foregroundStyle(Palette.accent)
            if let day = mode.day {
                Text(DailyPuzzle.date(for: day).formatted(.dateTime.month(.wide).day().year()))
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSoft)
            }

            HStack(spacing: 18) {
                value("\(moves)", "moves")
                value(DailyPuzzle.formatted(seconds: seconds), "time")
                value("\(peeks)", peeks == 1 ? "peek" : "peeks")
            }
            .padding(.top, 2)

            Text("\(PuzzleGame.columns) × \(PuzzleGame.rows)")
                .font(.caption)
                .foregroundStyle(Palette.inkSoft)
        }
        .padding(26)
        .frame(width: 320)
        .background(Palette.sunset.opacity(0.08))
        .background(Palette.surface)
    }

    private func value(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.bold())
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(Palette.inkSoft)
        }
    }
}
