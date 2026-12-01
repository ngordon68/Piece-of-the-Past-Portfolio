//
//  FreePlayPaywall.swift
//  GuessTheMemory
//

import SwiftUI

/// Shown when a player without the unlock taps Free Play. One purchase, no
/// subscription, so the pitch is short and the price sits on the button.
struct FreePlayPaywall: View {
    let onUnlocked: () -> Void
    let onClose: () -> Void

    private let store = PurchaseStore.shared

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            VStack(spacing: 20) {
                DefaultPuzzleArtwork()
                    .frame(width: 130, height: 130)
                    .clipShape(.rect(cornerRadius: 20))
                    .overlay {
                        PuzzleGridOverlay()
                            .stroke(.white.opacity(0.55), lineWidth: 1)
                    }
                    .shadow(radius: 10, y: 4)

                Text("Unlock Free Play")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.ink)

                VStack(alignment: .leading, spacing: 16) {
                    point("photo.on.rectangle",
                          "Any photo you like",
                          "Puzzle any picture from your library, not only today's memory.")
                    point("infinity",
                          "Play as often as you like",
                          "No daily limit, unlimited peeks, and shuffle whenever you want.")
                    point("checkmark.seal",
                          "Pay once, keep it",
                          "A single purchase. No subscription and no ads. The daily stays free.")
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 28)

            Spacer(minLength: 0)

            VStack(spacing: 12) {
                if let errorMessage = store.errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Palette.inkSoft)
                }

                Button {
                    Task {
                        if store.productUnavailable {
                            await store.retryLoading()
                        } else {
                            await store.purchase()
                        }
                    }
                } label: {
                    Group {
                        if store.isPurchasing || store.isLoadingProduct {
                            ProgressView()
                        } else if let price = store.freePlayPrice {
                            Text("Unlock for \(price)")
                        } else if store.productUnavailable {
                            Text("Try Again")
                        } else {
                            Text("Loading…")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Palette.onAccent)
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.isPurchasing || store.isLoadingProduct
                          || (store.freePlayPrice == nil && !store.productUnavailable))

                HStack(spacing: 24) {
                    Button("Restore Purchase") {
                        Task { await store.restore() }
                    }
                    Button("Not now", action: onClose)
                }
                .font(.subheadline)
                .disabled(store.isPurchasing)
            }
            .controlSize(.large)
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.background.ignoresSafeArea())
        .task { await store.refresh() }
        // Covers a purchase, a restore, and an Ask to Buy approval arriving while open.
        .onChange(of: store.ownsFreePlay) { _, owned in
            if owned { onUnlocked() }
        }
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
    FreePlayPaywall(onUnlocked: {}, onClose: {})
}
