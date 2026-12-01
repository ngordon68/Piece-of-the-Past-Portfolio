//
//  DailyCalendarViewModel.swift
//  GuessTheMemory
//

import SwiftUI

/// The month arithmetic behind the archive grid.
@Observable
@MainActor
final class DailyCalendarViewModel {
    let today = DailyPuzzle.today

    var monthAnchor = Date.now
    var selectedDay: Int?

    private let store: DailyStore
    private let calendar = Calendar.current

    init(store: DailyStore? = nil) {
        self.store = store ?? .shared
        #if DEBUG
        // The seeded history sits mostly in the month before; show the fuller page.
        if ScreenshotMode.scene == .calendar { shiftMonth(by: -1) }
        #endif
    }

    func result(for day: Int) -> DailyResult? { store.result(for: day) }

    /// Nothing can create a late result any more, so the key is only worth showing
    /// while records that predate that still exist.
    var hasLateResults: Bool {
        store.results.values.contains { $0.isReplay }
    }

    var monthTitle: String {
        monthAnchor.formatted(.dateTime.month(.wide).year())
    }

    var isShowingCurrentMonth: Bool {
        calendar.isDate(monthAnchor, equalTo: .now, toGranularity: .month)
    }

    func shiftMonth(by delta: Int) {
        guard let moved = calendar.date(byAdding: .month, value: delta, to: monthAnchor) else { return }
        monthAnchor = moved
    }

    var orderedWeekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    /// Day indices for the visible month, padded with nils so the 1st lands under the
    /// right weekday.
    var monthCells: [Int?] {
        guard let interval = calendar.dateInterval(of: .month, for: monthAnchor) else { return [] }
        let firstDay = DailyPuzzle.day(containing: interval.start)
        let dayCount = calendar.range(of: .day, in: .month, for: monthAnchor)?.count ?? 0

        let weekday = calendar.component(.weekday, from: interval.start)
        let leading = (weekday - calendar.firstWeekday + 7) % 7

        return Array(repeating: nil, count: leading) + (0..<dayCount).map { firstDay + $0 }
    }

    func dayNumber(_ day: Int) -> Int {
        calendar.component(.day, from: DailyPuzzle.date(for: day))
    }
}
