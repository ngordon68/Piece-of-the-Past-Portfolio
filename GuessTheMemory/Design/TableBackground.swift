//
//  TableBackground.swift
//  GuessTheMemory
//

import SwiftUI

/// A wooden tabletop drawn behind the play screens, so the pieces read as if they've
/// been tipped out of the box onto a real table.
///
/// What makes it a table rather than a floor: a few wide boards that run the whole
/// length of the screen with no end joints, the arched "cathedral" figure you get on
/// flat-sawn tabletop boards, and a varnished sheen across the top.
///
/// The boards are drawn rather than loaded from an image so they stay crisp at any
/// size, follow light/dark mode, and cost nothing in the bundle. A fixed seed keeps
/// the grain identical from launch to launch — it's the same table every time.
struct TableBackground: View {
    @Environment(\.colorScheme) private var scheme

    /// Roughly how wide a board is; the count is rounded so boards fill the width.
    private let boardWidth: CGFloat = 150
    private let seed: UInt64 = 0x7AB1E

    var body: some View {
        let wood = scheme == .dark ? Palette.Wood.walnut : Palette.Wood.oak

        Canvas { context, size in
            var rng = SeededGenerator(seed: seed)
            let boards = max(3, Int((size.width / boardWidth).rounded()))
            let width = size.width / CGFloat(boards)

            for index in 0..<boards {
                let rect = CGRect(x: CGFloat(index) * width, y: 0, width: width, height: size.height)
                drawBoard(in: rect, wood: wood, context: context, rng: &rng)
            }

            // Varnish: a broad, soft reflection running diagonally across the top.
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(stops: [
                                                   .init(color: .clear, location: 0.15),
                                                   .init(color: wood.sheen, location: 0.38),
                                                   .init(color: .clear, location: 0.6),
                                               ]),
                                               startPoint: .zero,
                                               endPoint: CGPoint(x: size.width, y: size.height)))

            // Lamp light: a warm pool in the middle that falls off towards the edges.
            let center = CGPoint(x: size.width / 2, y: size.height * 0.42)
            let radius = max(size.width, size.height) * 0.75
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .radialGradient(Gradient(colors: [wood.glow, .clear, wood.shade]),
                                               center: center,
                                               startRadius: 0,
                                               endRadius: radius))
        }
        .accessibilityHidden(true)
    }

    private func drawBoard(in rect: CGRect,
                           wood: Palette.Wood.Tones,
                           context: GraphicsContext,
                           rng: inout SeededGenerator) {
        var context = context
        context.clip(to: Path(rect))
        context.fill(Path(rect), with: .color(wood.planks.randomElement(using: &rng)!))

        // Each board is very slightly crowned, so it catches less light at its edges.
        let edge = wood.grain.opacity(0.06)
        context.fill(Path(rect),
                     with: .linearGradient(Gradient(stops: [
                                               .init(color: edge, location: 0),
                                               .init(color: .clear, location: 0.18),
                                               .init(color: .clear, location: 0.82),
                                               .init(color: edge, location: 1),
                                           ]),
                                           startPoint: CGPoint(x: rect.minX, y: rect.midY),
                                           endPoint: CGPoint(x: rect.maxX, y: rect.midY)))

        drawPores(in: rect, wood: wood, context: context, rng: &rng)
        let figure = drawCathedral(in: rect, wood: wood, context: context, rng: &rng)
        drawStraightGrain(in: rect, outside: figure, wood: wood, context: context, rng: &rng)

        // The glue line between boards: a hairline of shadow with a catch of light
        // beside it. No butt joints — tabletop boards run the full length.
        context.fill(Path(CGRect(x: rect.minX, y: rect.minY, width: 1, height: rect.height)),
                     with: .color(wood.seam.opacity(0.8)))
        context.fill(Path(CGRect(x: rect.minX + 1, y: rect.minY, width: 1, height: rect.height)),
                     with: .color(wood.glow.opacity(0.5)))
    }

    /// Fine open pores: short dashes along the grain that give the surface its tooth.
    private func drawPores(in rect: CGRect,
                           wood: Palette.Wood.Tones,
                           context: GraphicsContext,
                           rng: inout SeededGenerator) {
        var pores = Path()
        let count = Int(rect.width * rect.height / 260)
        for _ in 0..<count {
            let x = CGFloat.random(in: rect.minX...rect.maxX, using: &rng)
            let y = CGFloat.random(in: rect.minY...rect.maxY, using: &rng)
            pores.move(to: CGPoint(x: x, y: y))
            pores.addLine(to: CGPoint(x: x + CGFloat.random(in: -0.4...0.4, using: &rng),
                                      y: y + CGFloat.random(in: 2...7, using: &rng)))
        }
        context.stroke(pores, with: .color(wood.grain.opacity(wood.grainOpacity.lowerBound)), lineWidth: 0.6)
    }

    /// The nested arches of flat-sawn grain. Returns the horizontal band the figure
    /// covers, so the straight grain can run either side of it.
    private func drawCathedral(in rect: CGRect,
                               wood: Palette.Wood.Tones,
                               context: GraphicsContext,
                               rng: inout SeededGenerator) -> ClosedRange<CGFloat> {
        let centerX = rect.midX + CGFloat.random(in: -0.12...0.12, using: &rng) * rect.width
        let apex = rect.minY + CGFloat.random(in: -0.15...0.45, using: &rng) * rect.height
        let spread = rect.width * CGFloat.random(in: 0.028...0.04, using: &rng)
        let step = CGFloat.random(in: 16...26, using: &rng)
        let limit = min(centerX - rect.minX, rect.maxX - centerX) - 4
        let rings = Int(CGFloat.random(in: 0.7...0.9, using: &rng) * limit / spread)

        var widest: CGFloat = 0
        for ring in 0..<max(rings, 1) {
            let halfWidth = 5 + CGFloat(ring) * spread
            let top = apex + CGFloat(ring) * step
            // How far the arch falls before its legs straighten out down the board.
            let shoulder = halfWidth * CGFloat.random(in: 2.2...3.0, using: &rng)
            let lean = CGFloat.random(in: 0.01...0.03, using: &rng)
            let phase = CGFloat.random(in: 0...(2 * .pi), using: &rng)
            widest = halfWidth

            var path = Path()
            // Left leg, from the bottom of the board up to the shoulder…
            var y = rect.maxY + 4
            path.move(to: leg(centerX - halfWidth, y, top + shoulder, lean, phase, side: -1))
            while y > top + shoulder {
                y -= 8
                path.addLine(to: leg(centerX - halfWidth, max(y, top + shoulder), top + shoulder, lean, phase, side: -1))
            }
            // …over the arch…
            for t in stride(from: -1.0, through: 1.0, by: 0.05) {
                let u = CGFloat(t)
                path.addLine(to: CGPoint(x: centerX + u * halfWidth,
                                         y: top + shoulder * pow(abs(u), 2.4)))
            }
            // …and down the right leg.
            y = top + shoulder
            while y < rect.maxY + 4 {
                y += 8
                path.addLine(to: leg(centerX + halfWidth, y, top + shoulder, lean, phase, side: 1))
            }

            context.stroke(path,
                           with: .color(wood.grain.opacity(Double.random(in: wood.grainOpacity, using: &rng))),
                           lineWidth: CGFloat.random(in: 0.6...1.6, using: &rng))
        }
        return (centerX - widest)...(centerX + widest)
    }

    /// A point on a cathedral leg: it drifts gently outward and wavers as it runs down.
    private func leg(_ x: CGFloat, _ y: CGFloat, _ start: CGFloat,
                     _ lean: CGFloat, _ phase: CGFloat, side: CGFloat) -> CGPoint {
        let run = max(0, y - start)
        return CGPoint(x: x + side * run * lean + 1.5 * sin(y * 0.02 + phase), y: y)
    }

    /// Long, nearly straight grain down the parts of the board the arches don't reach.
    private func drawStraightGrain(in rect: CGRect,
                                   outside figure: ClosedRange<CGFloat>,
                                   wood: Palette.Wood.Tones,
                                   context: GraphicsContext,
                                   rng: inout SeededGenerator) {
        let lines = Int(rect.width / 9)
        for _ in 0..<lines {
            let baseX = CGFloat.random(in: rect.minX + 2...rect.maxX - 2, using: &rng)
            if figure.contains(baseX) { continue }
            let amplitude = CGFloat.random(in: 0.6...2.5, using: &rng)
            let frequency = CGFloat.random(in: 0.003...0.009, using: &rng)
            let phase = CGFloat.random(in: 0...(2 * .pi), using: &rng)

            var path = Path()
            var y = rect.minY - 4
            path.move(to: CGPoint(x: baseX + amplitude * sin(phase), y: y))
            while y < rect.maxY + 4 {
                y += 8
                path.addLine(to: CGPoint(x: baseX + amplitude * sin(y * frequency + phase)
                                              + 0.5 * sin(y * frequency * 6 + phase),
                                         y: y))
            }
            context.stroke(path,
                           with: .color(wood.grain.opacity(Double.random(in: wood.grainOpacity, using: &rng))),
                           lineWidth: CGFloat.random(in: 0.5...1.4, using: &rng))
        }
    }
}

#Preview {
    TableBackground()
        .ignoresSafeArea()
}
