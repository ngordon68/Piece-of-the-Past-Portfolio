//
//  DefaultPuzzleArtwork.swift
//  GuessTheMemory
//

import SwiftUI

/// The built-in scene, used when the player has no photo for the day.
/// Drawn in the app's faded-album palette — a sunset an hour after it happened —
/// while keeping enough distinct shapes that every piece stays recognizable.
struct DefaultPuzzleArtwork: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            // Sizes key off the shorter edge so the scene reads the same whether the
            // board is square (16 × 16) or portrait.
            let s = min(w, h)

            ZStack {
                // Sky
                LinearGradient(colors: [Palette.Artwork.skyHigh,
                                        Palette.Artwork.skyMid,
                                        Palette.Artwork.skyLow,
                                        Palette.Artwork.skyGlow],
                               startPoint: .top, endPoint: .center)

                // Sun
                Circle()
                    .fill(RadialGradient(colors: [Palette.Artwork.sunCore,
                                                  Palette.Artwork.sunMid,
                                                  Palette.Artwork.sunEdge],
                                         center: .center, startRadius: 0, endRadius: s * 0.22))
                    .frame(width: s * 0.44)
                    .position(x: w * 0.65, y: h * 0.3)

                // Stars
                ForEach(0..<14, id: \.self) { i in
                    Image(systemName: "sparkle")
                        .font(.system(size: s * 0.045))
                        .foregroundStyle(Palette.Artwork.star.opacity(0.85))
                        .position(x: w * (0.08 + Double((i * 37) % 85) / 100),
                                  y: h * (0.03 + Double((i * 17) % 20) / 100))
                }

                // Back mountains
                MountainShape(peaks: [0.45, 0.30, 0.42, 0.28, 0.40])
                    .fill(LinearGradient(colors: [Palette.Artwork.ridgeFar,
                                                  Palette.Artwork.ridgeFarDeep],
                                         startPoint: .top, endPoint: .bottom))

                // Front hills
                MountainShape(peaks: [0.62, 0.52, 0.58, 0.50])
                    .fill(LinearGradient(colors: [Palette.Artwork.hillNear,
                                                  Palette.Artwork.hillMid,
                                                  Palette.Artwork.hillDeep],
                                         startPoint: .top, endPoint: .bottom))

                // Lake
                Ellipse()
                    .fill(LinearGradient(colors: [Palette.Artwork.waterHigh,
                                                  Palette.Artwork.waterLow],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 1.1, height: h * 0.22)
                    .position(x: w * 0.4, y: h * 0.82)

                // Trees
                ForEach(0..<5, id: \.self) { i in
                    Image(systemName: "tree.fill")
                        .font(.system(size: s * 0.12))
                        .foregroundStyle(Palette.Artwork.foliage)
                        .position(x: w * (0.1 + Double(i) * 0.2), y: h * (0.62 + Double(i % 2) * 0.03))
                }

                // Sailboat
                Image(systemName: "sailboat.fill")
                    .font(.system(size: s * 0.15))
                    .foregroundStyle(Palette.Artwork.sail, Palette.Artwork.hull)
                    // Clear of the title, which now runs to two longer lines.
                    .position(x: w * 0.24, y: h * 0.72)

                // Title
                Text(AppInfo.artworkTitle)
                    .font(.system(size: s * 0.095, weight: .black, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.Artwork.title)
                    .shadow(color: .black.opacity(0.45), radius: 8)
                    .position(x: w * 0.5, y: h * 0.9)
            }
        }
    }
}

/// A jagged ridge line; `peaks` are heights as a fraction of the view height.
private struct MountainShape: Shape {
    let peaks: [Double]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        let step = rect.width / Double(peaks.count * 2)
        path.addLine(to: CGPoint(x: rect.minX, y: rect.height * (peaks[0] + 0.08)))
        for (i, peak) in peaks.enumerated() {
            let x = Double(i * 2 + 1) * step
            path.addLine(to: CGPoint(x: x, y: rect.height * peak))
            path.addLine(to: CGPoint(x: x + step, y: rect.height * (peak + 0.08)))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
