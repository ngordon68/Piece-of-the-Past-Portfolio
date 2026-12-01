//
//  OnboardingView.swift
//  GuessTheMemory
//

import SwiftUI

/// Shown once, on first launch: three pages lifted from the App Store screenshots,
/// so the player knows what the game is before being asked for their photos.
struct OnboardingView: View {
    let onFinish: () -> Void

    @State private var page = 0

    private let pages: [(image: String, label: String)] = [
        ("Onboarding1", "Relive your memories in a fun puzzle"),
        ("Onboarding2", "Share the memory with friends and family"),
        ("Onboarding3", "Make it a daily ritual"),
    ]

    private var isLastPage: Bool { page == pages.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { index in
                    Image(pages[index].image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 28))
                        .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .accessibilityLabel(pages[index].label)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            pageDots
                .padding(.vertical, 12)

            HStack(spacing: 12) {
                if !isLastPage {
                    Button("Skip", action: onFinish)
                        .buttonStyle(.raisedSecondary)
                }
                Button(isLastPage ? "Get Started" : "Next") {
                    if isLastPage {
                        onFinish()
                    } else {
                        withAnimation { page += 1 }
                    }
                }
                .buttonStyle(.raised)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .background(Palette.background.ignoresSafeArea())
        // The artwork is light-only, so the controls around it stay light too.
        .environment(\.colorScheme, .light)
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(pages.indices, id: \.self) { index in
                Circle()
                    .fill(index == page ? Palette.accent : Palette.inkFaint.opacity(0.4))
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(page + 1) of \(pages.count)")
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
