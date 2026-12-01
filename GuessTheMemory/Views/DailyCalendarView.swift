//
//  DailyCalendarView.swift
//  GuessTheMemory
//

import SwiftUI

/// A month at a time of past dailies — a read-only archive. Solved days can be
/// revisited and their photo seen again; missed days stay missed.
struct DailyCalendarView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model = DailyCalendarViewModel()

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                monthHeader
                weekdayHeader
                grid
                legend
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle("Past puzzles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: Binding(get: { model.selectedDay.map(DaySelection.init) },
                                 set: { model.selectedDay = $0?.day })) { selection in
                DailyDetailView(day: selection.day)
            }
        }
    }

    /// `sheet(item:)` needs something Identifiable; a bare day index isn't.
    private struct DaySelection: Identifiable {
        let day: Int
        var id: Int { day }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                model.shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityLabel("Previous month")

            Spacer()
            Text(model.monthTitle)
                .font(.headline)
            Spacer()

            Button {
                model.shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityLabel("Next month")
            .disabled(model.isShowingCurrentMonth)
        }
        .buttonStyle(.bordered)
        .tint(Palette.ink)
    }

    private var weekdayHeader: some View {
        HStack(spacing: 6) {
            ForEach(model.orderedWeekdaySymbols, id: \.self) { symbol in
                Text(symbol)
                    .font(.caption2)
                    .foregroundStyle(Palette.inkSoft)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Array(model.monthCells.enumerated()), id: \.offset) { _, day in
                if let day {
                    cell(for: day)
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
    }

    private func cell(for day: Int) -> some View {
        let result = model.result(for: day)
        let isFuture = day > model.today
        let isToday = day == model.today

        return Button {
            model.selectedDay = day
        } label: {
            Text("\(model.dayNumber(day))")
                .font(.footnote.weight(isToday ? .bold : .regular))
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(background(for: result, isFuture: isFuture), in: .rect(cornerRadius: 8))
                .foregroundStyle(result != nil && !(result?.isReplay ?? false)
                                 ? AnyShapeStyle(Palette.onAccent) : AnyShapeStyle(Palette.ink))
                .opacity(isFuture ? 0.3 : 1)
                .overlay {
                    if isToday {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(.tint, lineWidth: 2)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(isFuture)
        // The fill colour carries the result, so say it too.
        .accessibilityValue(accessibilityValue(for: result, isFuture: isFuture))
    }

    private func background(for result: DailyResult?, isFuture: Bool) -> AnyShapeStyle {
        guard let result else {
            return AnyShapeStyle(Palette.surfaceSunken)
        }
        // A replay is marked differently from a day earned on the day itself.
        return result.isReplay
            ? AnyShapeStyle(Palette.accent.opacity(0.28))
            : AnyShapeStyle(Palette.accent)
    }

    private func accessibilityValue(for result: DailyResult?, isFuture: Bool) -> String {
        if isFuture { return "Upcoming" }
        guard let result else { return "Missed" }
        return result.isReplay ? "Played late" : "Solved"
    }

    private var legend: some View {
        HStack(spacing: 16) {
            key(Palette.accent, "Solved")
            if model.hasLateResults {
                key(Palette.accent.opacity(0.28), "Played late")
            }
            key(Palette.surfaceSunken, "Missed")
        }
        .font(.caption2)
        .foregroundStyle(Palette.inkSoft)
    }

    private func key(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 11, height: 11)
            Text(label)
        }
    }

}

#Preview {
    DailyCalendarView()
}
