//
//  PermissionExplainer.swift
//  GuessTheMemory
//

import SwiftUI

/// Shown once, before the system's Photos prompt. Asking cold is the single biggest
/// cause of a denial, and a denial here costs the player the whole point of the app.
struct PermissionExplainer: View {
    let onContinue: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            VStack(spacing: 20) {
                DefaultPuzzleArtwork()
                    .frame(width: 130, height: 130)
                    .clipShape(.rect(cornerRadius: 20))
                    .shadow(radius: 10, y: 4)

                Text("Your photos, your puzzle")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.ink)

                VStack(alignment: .leading, spacing: 16) {
                    point("calendar",
                          "One memory a day",
                          "Each daily is a photo you took on today's date in an earlier year.")
                    point("lock",
                          "Nothing leaves your device",
                          "Photos are read on your phone to cut the puzzle. They are never uploaded or shared unless you choose to share them.")
                    point("hand.raised",
                          "You stay in control",
                          "Allow a selection instead of the whole library, or change your mind later in Settings.")
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 28)

            Spacer(minLength: 0)

            VStack(spacing: 12) {
                Button(action: onContinue) {
                    Text("Choose Photos")
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(Palette.onAccent)
                }
                .buttonStyle(.borderedProminent)

            }
            .controlSize(.large)
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.background.ignoresSafeArea())
    }

    private func point(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 28)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSoft)
            }
        }
    }
}

#Preview {
    PermissionExplainer(onContinue: {}, onSkip: {})
}
