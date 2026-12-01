//
//  WeekStrip.swift
//  GuessTheMemory
//

import SwiftUI

struct WeekStrip: View {
    let today: Int
    let isSolved: (Int) -> Bool

    private var days: [Int] { Array((today - 3)...(today + 3)) }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days, id: \.self) { day in
                VStack(spacing: 10) {
                    mark(for: day)
                        .frame(width: 44, height: 44)
                    Text(DailyPuzzle.date(for: day).formatted(.dateTime.weekday(.narrow)))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Palette.inkSoft)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityLabel(for: day))
            }
        }
    }

    @ViewBuilder
    private func mark(for day: Int) -> some View {
        if isSolved(day) {
            Image(systemName: "checkmark")
                .font(.body.weight(.heavy))
                .foregroundStyle(Palette.onAmber)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Palette.amber, in: .circle)
                .background {
                    Circle()
                        .fill(Palette.amberEdge)
                        .offset(y: 3)
                }
        } else if day == today {
            Circle()
                .strokeBorder(Palette.accent,
                              style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [8, 7]))
        } else {
            Circle()
                .fill(Palette.surfaceSunken)
        }
    }

    private func accessibilityLabel(for day: Int) -> String {
        let name = DailyPuzzle.date(for: day).formatted(.dateTime.weekday(.wide))
        if isSolved(day) { return "\(name), solved" }
        if day == today { return "\(name), today, not yet solved" }
        return day > today ? "\(name), upcoming" : "\(name), missed"
    }
}
