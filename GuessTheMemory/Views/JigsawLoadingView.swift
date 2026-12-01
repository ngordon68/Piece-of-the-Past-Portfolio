//  JigsawLoadingView.swift
//  Piece of the Past — jigsaw loading animation (SwiftUI, iOS 16+ / iPadOS 16+).
//
//  Usage:
//      JigsawLoadingView(status: "Finding a day from your past…", isReady: photoLoaded) {
//          // called once the board has assembled and the seams have closed
//      }
//
//  • Loops (3 s cycle: pieces fly in → snap → sheen → clear) while isReady == false.
//  • When isReady flips to true, the current cycle keeps its pieces (or the next
//    cycle starts if they were already clearing), seams close, then onFinished fires.
//  • Board is 272 pt on compact width (iPhone), 400 pt on regular width (iPad).
//  • Light/dark follows the system color scheme.

import SwiftUI

enum JigsawEntry: Int { case scatter = 0, cascade = 1, spiral = 2 }

struct JigsawLoadingView: View {
    var status: String
    var isReady: Bool = false
    var entry: JigsawEntry = .scatter
    var showsBackground: Bool = true
    var onFinished: (() -> Void)? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var start = Date()
    @State private var readyStart: Date? = nil
    @State private var finished = false

    private let cycle: Double = 3.0
    private let readyLength: Double = 2.6

    var body: some View {
        let theme = scheme == .dark ? JigsawTheme.dark : JigsawTheme.light
        let regular = sizeClass == .regular
        let board: CGFloat = regular ? 400 : 272
        ZStack {
            if showsBackground { theme.screen.ignoresSafeArea() }
            VStack(spacing: regular ? 64 : 52) {
                TimelineView(.animation(paused: finished)) { ctx in
                    let (lt, ready) = phase(at: ctx.date)
                    JigsawBoard(size: board, lt: lt, ready: ready, entry: entry, dark: scheme == .dark, theme: theme)
                }
                .frame(width: board, height: board)
                .accessibilityHidden(true)
                Text(status)
                    .font((regular ? Font.title3 : .body).weight(.medium))
                    .kerning(-0.2)
                    // Often shown straight on the wood, so it takes the table's ink.
                    .foregroundStyle(Palette.tableInk)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.35), value: status)
            }
            .padding(.bottom, regular ? 20 : 40)
        }
        .onAppear { start = Date() }
        .onChange(of: isReady) { _, ready in if ready { scheduleReady() } }
        .task { if isReady { scheduleReady() } }
    }

    private func phase(at date: Date) -> (Double, Bool) {
        if let rs = readyStart, date >= rs {
            return (min(date.timeIntervalSince(rs), readyLength + 0.5), true)
        }
        let t = max(0, date.timeIntervalSince(start))
        return (t.truncatingRemainder(dividingBy: cycle), false)
    }

    private func scheduleReady() {
        guard readyStart == nil else { return }
        let now = Date()
        let t = max(0, now.timeIntervalSince(start))
        let cycleStart = start.addingTimeInterval(floor(t / cycle) * cycle)
        // If pieces haven't started clearing yet, resolve within this cycle.
        let rs = (t.truncatingRemainder(dividingBy: cycle) < 2.3) ? cycleStart : cycleStart.addingTimeInterval(cycle)
        readyStart = rs
        let delay = rs.timeIntervalSince(now) + readyLength
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, delay)) {
            finished = true
            onFinished?()
        }
    }
}

// MARK: - Board

private struct JigsawBoard: View {
    let size: CGFloat, lt: Double, ready: Bool, entry: JigsawEntry, dark: Bool, theme: JigsawTheme

    var body: some View {
        let s = size / 4, m = s * 0.3, pieceBox = s + 2 * m, pad = s * 0.08
        let seam = ready ? Ease.inOutCubic(cl((lt - 1.8) / 0.5)) : 0
        let settle = ready ? 1 + 0.025 * sin(.pi * cl((lt - 1.8) / 0.5)) + 0.02 * cl((lt - 2.3) / 1.2) : 1
        let sheenK = cl((lt - 1.72) / 0.65)

        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: pad * 1.6)
                .fill(theme.tray)
                .frame(width: size + 2 * pad, height: size + 2 * pad)
                .offset(x: -pad, y: -pad)
                .opacity(1 - seam * 0.6)
            ForEach(PIECES.indices, id: \.self) { i in
                let p = PIECES[i]
                PieceShape(edges: p.edges)
                    .stroke(theme.slot, lineWidth: 1.2)
                    .frame(width: pieceBox, height: pieceBox)
                    .offset(x: CGFloat(p.c) * s - m, y: CGFloat(p.r) * s - m)
                    .opacity(1 - seam)
            }
            ForEach(PIECES.indices, id: \.self) { i in
                let p = PIECES[i]
                let st = state(p, s: s)
                PieceShape(edges: p.edges)
                    .fill(dark ? p.dark : p.light)
                    .overlay(PieceShape(edges: p.edges).stroke(theme.stroke.opacity(1 - seam), style: StrokeStyle(lineWidth: 1.2, lineJoin: .round)))
                    .frame(width: pieceBox, height: pieceBox)
                    .scaleEffect(st.sc)
                    .rotationEffect(.degrees(st.rot))
                    .shadow(color: theme.shadow.opacity(0.14 + 0.2 * st.lift), radius: (2 + 16 * st.lift) / 2, x: 0, y: 1 + 12 * st.lift)
                    .offset(x: CGFloat(p.c) * s - m + st.x, y: CGFloat(p.r) * s - m + st.y)
                    .opacity(st.op)
            }
            if sheenK > 0 && sheenK < 1 {
                LinearGradient(colors: [.clear, theme.sheen, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: size * 0.35, height: size * 2)
                    .rotationEffect(.degrees(20))
                    .offset(x: size * (-0.6 + 1.9 * Ease.inOutCubic(sheenK)), y: -size * 0.5)
                    .frame(width: size, height: size, alignment: .topLeading)
                    .clipped()
                    .allowsHitTesting(false)
            }
        }
        .frame(width: size, height: size, alignment: .topLeading)
        .scaleEffect(settle)
    }

    private struct PieceState { var x = 0.0, y = 0.0, rot = 0.0, sc = 1.0, op = 1.0, lift = 0.0 }

    private func state(_ p: PieceData, s: CGFloat) -> PieceState {
        let B = Double(s) * 4, sd = Double(s)
        let o = Double(p.order[entry.rawValue])
        let d = o * 0.07, fly = 0.6
        let k = cl((lt - d) / fly)
        let e = Ease.outCubic(k)
        var st = PieceState(op: cl(k * 4), lift: 1 - e)
        let cx = (Double(p.c) - 1.5) * sd, cy = (Double(p.r) - 1.5) * sd
        switch entry {
        case .scatter:
            st.x = cos(p.ang) * B * p.rad * (1 - e)
            st.y = sin(p.ang) * B * p.rad * (1 - e)
            st.rot = p.rot * (1 - Ease.outBack(k))
            st.sc = 1 + 0.14 * (1 - e)
        case .cascade:
            st.y = -(B * 1.1 + Double(3 - p.r) * sd * 0.4) * (1 - Ease.outBack(k))
            st.rot = p.rot * 0.12 * (1 - e)
            st.op = cl(k * 6)
        case .spiral:
            let rs = hypot(cx, cy), a0 = atan2(cy, cx)
            let a = a0 + (1 - e) * 2.4, rr = rs + (1 - e) * B * 0.95
            st.x = cos(a) * rr - cx; st.y = sin(a) * rr - cy
            st.rot = -130 * (1 - Ease.outBack(k))
            st.sc = 0.6 + 0.4 * e
        }
        st.sc *= 1 + 0.06 * sin(.pi * cl((lt - d - fly * 0.8) / 0.2))
        if !ready {
            let x2 = Ease.inOutCubic(cl((lt - 2.35 - o * 0.015) / 0.35))
            st.sc *= 1 - x2
            st.op *= 1 - cl((x2 - 0.8) * 5)
        }
        st.sc = max(st.sc, 0.001)
        return st
    }
}

// MARK: - Piece shape

struct PieceShape: Shape {
    /// top, right, bottom, left: 1 = tab out, -1 = blank in, 0 = flat
    let edges: [Int]
    private static let tab: [[(Double, Double)]] = [
        [(0.32, 0), (0.44, 0.03), (0.40, -0.06)],
        [(0.34, -0.16), (0.40, -0.27), (0.50, -0.27)],
        [(0.60, -0.27), (0.66, -0.16), (0.60, -0.06)],
        [(0.56, 0.03), (0.68, 0), (1, 0)],
    ]

    func path(in rect: CGRect) -> Path {
        let s = Double(rect.width) / 1.6, m = s * 0.3
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + m, y: rect.minY + m))
        func edge(_ sx: Double, _ sy: Double, _ dx: Double, _ dy: Double, _ nx: Double, _ ny: Double, _ sign: Int) {
            func pt(_ uv: (Double, Double)) -> CGPoint {
                let (u, v) = uv, sg = Double(sign)
                return CGPoint(x: rect.minX + m + sx + u * s * dx - v * s * sg * nx,
                               y: rect.minY + m + sy + u * s * dy - v * s * sg * ny)
            }
            if sign == 0 { path.addLine(to: pt((1, 0))); return }
            for seg in Self.tab { path.addCurve(to: pt(seg[2]), control1: pt(seg[0]), control2: pt(seg[1])) }
        }
        edge(0, 0, 1, 0, 0, -1, edges[0])
        edge(s, 0, 0, 1, 1, 0, edges[1])
        edge(s, s, -1, 0, 0, 1, edges[2])
        edge(0, s, 0, -1, -1, 0, edges[3])
        path.closeSubpath()
        return path
    }
}

// MARK: - Easing

private func cl(_ v: Double) -> Double { max(0, min(1, v)) }

private enum Ease {
    static func outCubic(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func inOutCubic(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func outBack(_ x: Double) -> Double { let c1 = 1.70158, c3 = c1 + 1; return 1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2) }
}

// MARK: - Theme & data

struct JigsawTheme {
    let screen, tray, slot, text, stroke, shadow, sheen: Color
    static let light = JigsawTheme(
        screen: Color(red: 0.972, green: 0.952, blue: 0.920),
        tray: Color(red: 0.927, green: 0.898, blue: 0.858),
        slot: Color(red: 0.853, green: 0.812, blue: 0.765),
        text: Color(red: 0.300, green: 0.249, blue: 0.208),
        stroke: Color(red: 0.404, green: 0.312, blue: 0.251, opacity: 0.22),
        shadow: Color(red: 0.235, green: 0.157, blue: 0.078),
        sheen: Color(red: 1, green: 0.98, blue: 0.933, opacity: 0.45)
    )
    static let dark = JigsawTheme(
        screen: Color(red: 0.094, green: 0.073, blue: 0.057),
        tray: Color(red: 0.137, green: 0.113, blue: 0.094),
        slot: Color(red: 0.224, green: 0.192, blue: 0.168),
        text: Color(red: 0.823, green: 0.789, blue: 0.739),
        stroke: Color(red: 0.056, green: 0.040, blue: 0.028, opacity: 0.45),
        shadow: Color.black,
        sheen: Color(red: 1, green: 0.92, blue: 0.8, opacity: 0.22)
    )
}

struct PieceData {
    let r: Int, c: Int
    let edges: [Int]      // top, right, bottom, left
    let order: [Int]      // entry order for scatter, cascade, spiral
    let ang: Double, rad: Double, rot: Double
    let light: Color, dark: Color
}

let PIECES: [PieceData] = [
        .init(r: 0, c: 0, edges: [0, 1, -1, 0], order: [15, 12, 12], ang: 1.2940, rad: 1.0321, rot: 16.06,
              light: Color(red: 0.614, green: 0.772, blue: 0.812),
              dark: Color(red: 0.530, green: 0.685, blue: 0.724)),
        .init(r: 0, c: 1, edges: [0, 1, 1, -1], order: [12, 13, 5], ang: 1.5753, rad: 1.2692, rot: 13.31,
              light: Color(red: 0.605, green: 0.783, blue: 0.770),
              dark: Color(red: 0.520, green: 0.695, blue: 0.683)),
        .init(r: 0, c: 2, edges: [0, 1, 1, -1], order: [8, 14, 6], ang: 4.6285, rad: 1.2256, rot: -4.18,
              light: Color(red: 0.629, green: 0.792, blue: 0.721),
              dark: Color(red: 0.544, green: 0.704, blue: 0.635)),
        .init(r: 0, c: 3, edges: [0, 0, -1, -1], order: [2, 15, 13], ang: 1.2771, rad: 1.3902, rot: -54.24,
              light: Color(red: 0.702, green: 0.815, blue: 0.690),
              dark: Color(red: 0.616, green: 0.726, blue: 0.604)),
        .init(r: 1, c: 0, edges: [1, 1, -1, 0], order: [1, 8, 4], ang: 1.8931, rad: 1.3852, rot: -32.43,
              light: Color(red: 0.694, green: 0.836, blue: 0.736),
              dark: Color(red: 0.608, green: 0.747, blue: 0.649)),
        .init(r: 1, c: 1, edges: [-1, 1, -1, -1], order: [3, 9, 0], ang: 5.4060, rad: 1.1430, rot: -5.02,
              light: Color(red: 0.753, green: 0.831, blue: 0.684),
              dark: Color(red: 0.667, green: 0.743, blue: 0.599)),
        .init(r: 1, c: 2, edges: [-1, 1, -1, -1], order: [4, 10, 1], ang: 5.6138, rad: 1.0806, rot: -7.64,
              light: Color(red: 0.812, green: 0.807, blue: 0.637),
              dark: Color(red: 0.724, green: 0.719, blue: 0.552)),
        .init(r: 1, c: 3, edges: [1, 0, -1, -1], order: [10, 11, 7], ang: 2.2976, rad: 1.3944, rot: 65.60,
              light: Color(red: 0.853, green: 0.775, blue: 0.608),
              dark: Color(red: 0.764, green: 0.687, blue: 0.523)),
        .init(r: 2, c: 0, edges: [1, -1, 1, 0], order: [6, 4, 11], ang: 2.4315, rad: 0.9761, rot: -60.80,
              light: Color(red: 0.853, green: 0.804, blue: 0.633),
              dark: Color(red: 0.764, green: 0.716, blue: 0.548)),
        .init(r: 2, c: 1, edges: [1, 1, -1, 1], order: [11, 5, 3], ang: 3.7192, rad: 1.1722, rot: 10.92,
              light: Color(red: 0.859, green: 0.765, blue: 0.600),
              dark: Color(red: 0.770, green: 0.677, blue: 0.515)),
        .init(r: 2, c: 2, edges: [1, 1, 1, -1], order: [0, 6, 2], ang: 1.4015, rad: 1.4486, rot: 18.16,
              light: Color(red: 0.837, green: 0.711, blue: 0.555),
              dark: Color(red: 0.748, green: 0.625, blue: 0.471)),
        .init(r: 2, c: 3, edges: [1, 0, 1, -1], order: [7, 7, 8], ang: 4.1427, rad: 1.1561, rot: -8.46,
              light: Color(red: 0.821, green: 0.665, blue: 0.523),
              dark: Color(red: 0.732, green: 0.580, blue: 0.440)),
        .init(r: 3, c: 0, edges: [-1, -1, 0, 0], order: [5, 0, 15], ang: 5.2022, rad: 1.2442, rot: 61.13,
              light: Color(red: 0.854, green: 0.712, blue: 0.561),
              dark: Color(red: 0.765, green: 0.626, blue: 0.477)),
        .init(r: 3, c: 1, edges: [1, -1, 0, 1], order: [14, 1, 10], ang: 4.5757, rad: 1.3800, rot: -37.25,
              light: Color(red: 0.829, green: 0.658, blue: 0.524),
              dark: Color(red: 0.740, green: 0.573, blue: 0.442)),
        .init(r: 3, c: 2, edges: [-1, 1, 0, 1], order: [13, 2, 9], ang: 3.5196, rad: 1.2904, rot: -28.09,
              light: Color(red: 0.794, green: 0.598, blue: 0.487),
              dark: Color(red: 0.705, green: 0.514, blue: 0.405)),
        .init(r: 3, c: 3, edges: [-1, 0, 0, -1], order: [9, 3, 14], ang: 5.2227, rad: 1.3957, rot: -10.65,
              light: Color(red: 0.811, green: 0.590, blue: 0.505),
              dark: Color(red: 0.722, green: 0.507, blue: 0.424))
]

// MARK: - Preview

#Preview {
    struct Demo: View {
        @State private var status = "Setting out the pieces…"
        @State private var ready = false
        var body: some View {
            JigsawLoadingView(status: status, isReady: ready)
                .task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    status = "Finding a day from your past…"
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    status = "Your memory is ready"
                    ready = true
                }
        }
    }
    return Demo()
}
