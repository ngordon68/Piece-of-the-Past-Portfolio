//
//  DailyStore.swift
//  GuessTheMemory
//

import Foundation

/// Everything the app remembers about dailies: results, the board in progress, and the
/// streak derived from them.
@Observable
@MainActor
final class DailyStore {
    static let shared = DailyStore()

    private(set) var results: [Int: DailyResult] = [:]
    private(set) var progress: DailyProgress?

    /// A missed day is forgiven once per this many days.
    static let freezeWindow = 7

    private let defaults: UserDefaults
    private let resultsKey = "daily.results.v2"
    private let progressKey = "daily.progress.v2"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        results = Self.decode([DailyResult].self, from: defaults, key: resultsKey)
            .map { Dictionary(uniqueKeysWithValues: $0.map { ($0.day, $0) }) } ?? [:]
        progress = Self.decode(DailyProgress.self, from: defaults, key: progressKey)
    }

    // MARK: - Results

    func result(for day: Int) -> DailyResult? { results[day] }

    func isSolved(_ day: Int) -> Bool { results[day] != nil }

    /// Records a finished puzzle. The first finish of a day wins, so a replay can never
    /// overwrite the result earned on the day itself.
    func record(day: Int, moves: Int, seconds: TimeInterval, peeks: Int, isReplay: Bool,
                photo: PhotoReference? = nil) {
        guard results[day] == nil else { return }
        results[day] = DailyResult(day: day, moves: moves, seconds: seconds,
                                   peeks: peeks, finished: .now, isReplay: isReplay,
                                   photo: photo)
        persistResults()
        if progress?.day == day { clearProgress() }
    }

    // MARK: - Progress

    func progress(for day: Int) -> DailyProgress? {
        progress?.day == day ? progress : nil
    }

    func saveProgress(day: Int, slots: [Int], moves: Int, elapsed: TimeInterval, peeksUsed: Int) {
        let updated = DailyProgress(day: day, slots: slots, moves: moves,
                                    elapsed: elapsed, peeksUsed: peeksUsed)
        guard updated != progress else { return }
        progress = updated
        persist(updated, key: progressKey)
    }

    func clearProgress() {
        progress = nil
        defaults.removeObject(forKey: progressKey)
    }

    // MARK: - Streak

    /// Days that count toward a streak: earned on the day itself, not replayed later.
    var streakDays: Set<Int> {
        Set(results.values.filter { !$0.isReplay }.map(\.day))
    }

    var streak: StreakState { streak(asOf: DailyPuzzle.today) }

    func streak(asOf today: Int) -> StreakState {
        Self.streak(solvedDays: streakDays, today: today, freezeWindow: Self.freezeWindow)
    }

    /// Walks back from today counting solved days. A gap is forgiven once per
    /// `freezeWindow` days; a second gap inside that window ends the streak.
    ///
    /// Today not being played *yet* is never a miss — the streak only breaks once the
    /// day is actually gone.
    ///
    /// Pure and static so it can be exercised directly, without a store or a clock.
    static func streak(solvedDays solved: Set<Int>, today: Int, freezeWindow: Int) -> StreakState {
        var day = solved.contains(today) ? today : today - 1
        var length = 0
        // Each freeze remembers how long the streak was when it was spent.
        var freezes: [(day: Int, lengthBefore: Int)] = []
        // Nothing older than this can still be part of a live streak.
        let floor = today - 3650

        while day > floor {
            if solved.contains(day) {
                length += 1
            } else if freezes.contains(where: { $0.day - day < freezeWindow }) {
                break
            } else {
                freezes.append((day, length))
            }
            day -= 1
        }

        // The walk always ends on a gap, and that last freeze is the run ending rather
        // than a day being forgiven. A freeze only really held the streak together if
        // more solved days turned up behind it.
        let held = freezes.filter { length > $0.lengthBefore }
        let usingFreeze = held.contains { today - $0.day < freezeWindow }
        return StreakState(length: length, usingFreeze: usingFreeze)
    }

    // MARK: - Storage

    private func persistResults() {
        persist(Array(results.values.sorted { $0.day < $1.day }), key: resultsKey)
    }

    private func persist<T: Encodable>(_ value: T, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private static func decode<T: Decodable>(_ type: T.Type,
                                             from defaults: UserDefaults,
                                             key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
