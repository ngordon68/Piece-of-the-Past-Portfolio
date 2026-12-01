//
//  DailyReminder.swift
//  GuessTheMemory
//

import UserNotifications

/// Tells the player when a new daily is ready to play.
///
/// The puzzle turns over at local midnight, but nobody wants a buzz at midnight, so
/// the reminder lands at a civil hour instead. Each day gets its own one-off request
/// rather than a single repeating one, so a day that's already been solved can be
/// left out — the reminder only ever says something the player doesn't already know.
@MainActor
enum DailyReminder {
    /// Hour of the day, in the player's own time zone, the reminder arrives.
    static let hour = 9

    /// How many days ahead to keep scheduled. Every launch tops this back up, so it
    /// only runs dry for someone who hasn't opened the app in a week.
    static let daysAhead = 7

    private static let identifierPrefix = "daily.reminder."

    private static var center: UNUserNotificationCenter { .current() }

    // MARK: - Permission

    /// Asks once, the first time it's worth asking: just after a daily is finished,
    /// when "come back tomorrow" makes sense. After that the system remembers the
    /// answer and this does nothing.
    static func requestAuthorizationIfNeeded(store: DailyStore) async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        if granted {
            await reschedule(store: store)
        }
    }

    // MARK: - Scheduling

    /// Replaces whatever is pending with a fresh run of reminders. Cheap enough to call
    /// whenever anything changes — on launch, on returning to the app, after a solve.
    static func reschedule(store: DailyStore) async {
        let pending = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)

        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: break
        default: return
        }

        let today = DailyPuzzle.today
        for day in today..<(today + daysAhead) where !store.isSolved(day) {
            guard let fireDate = fireDate(for: day), fireDate > .now else { continue }
            let request = UNNotificationRequest(identifier: identifierPrefix + String(day),
                                                content: content(),
                                                trigger: trigger(at: fireDate))
            try? await center.add(request)
        }
    }

    private static func fireDate(for day: Int) -> Date? {
        Calendar.current.date(bySettingHour: hour, minute: 0, second: 0,
                              of: DailyPuzzle.date(for: day))
    }

    /// Matches on calendar components rather than an interval, so the reminder still
    /// arrives at nine local time after a clock change or a flight.
    private static func trigger(at date: Date) -> UNCalendarNotificationTrigger {
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute],
                                                         from: date)
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    private static func content() -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Today's puzzle is ready"
        content.body = "A memory from this day in an earlier year is waiting to be pieced together."
        content.sound = .default
        return content
    }
}
